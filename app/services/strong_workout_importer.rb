require "bigdecimal"
require "set"

class StrongWorkoutImporter
  class Error < StandardError; end

  BATCH_SIZE = 50
  KG_TO_LBS = BigDecimal("2.20462262185")

  def self.preview(raw_csv)
    new(raw_csv).preview
  end

  def self.call(
    user:,
    raw_csv:,
    source_weight_unit:,
    source_timezone:,
    storage_weight_unit:,
    approve_new_exercises: false,
    assisted_pullup_warmups: false,
    import_record: nil
  )
    new(raw_csv).import!(
      user: user,
      source_weight_unit: source_weight_unit,
      source_timezone: source_timezone,
      storage_weight_unit: storage_weight_unit,
      approve_new_exercises: approve_new_exercises,
      assisted_pullup_warmups: assisted_pullup_warmups,
      import_record: import_record
    )
  end

  def initialize(raw_csv)
    @raw_csv = raw_csv

    @parsed = StrongCsvParser.call(raw_csv)

    @mapping = StrongExerciseMapper.call(
      @parsed[:exercise_names]
    )
  end

  def preview
    counts = {
      rep_based_sets: 0,
      timed_activities: 0,
      rest_timer_records: 0
    }

    @parsed[:workouts].each do |workout|
      workout[:rows].each do |row|
        if row[:set_kind] == "rest"
          decimal(row[:seconds], "rest duration")

          counts[:rest_timer_records] += 1
          next
        end

        attributes = parse_set(row)

        if attributes[:set_kind] == "timed"
          counts[:timed_activities] += 1
        else
          counts[:rep_based_sets] += 1
        end
      end
    end

    @parsed[:summary].merge(counts).merge(
      matched_exercises: @mapping[:summary][:matched],
      proposed_new_exercises: @mapping[:summary][:proposed_new],
      unresolved_exercises: @mapping[:summary][:unresolved]
    )
  end

  def import!(
    user:,
    source_weight_unit:,
    source_timezone:,
    storage_weight_unit:,
    approve_new_exercises:,
    assisted_pullup_warmups:,
    import_record: nil
  )
    @user = user
    @source_weight_unit = source_weight_unit
    @storage_weight_unit = storage_weight_unit
    @source_timezone = source_timezone
    @assisted_pullup_warmups = assisted_pullup_warmups

    validate_units!

    @zone = Time.find_zone(source_timezone)

    unless @zone
      raise Error, "Invalid source timezone."
    end

    summary = preview

    if summary[:unresolved_exercises].positive?
      raise Error, "Resolve unmatched exercises before importing."
    end

    if summary[:proposed_new_exercises].positive? &&
       !approve_new_exercises

      raise Error, "Review and approve new exercises first."
    end

    import_record ||= WorkoutImport.new(user: user)

    raise Error, "Import ownership mismatch." unless import_record.user_id == user.id

    import_record.update!(
      user: user,
      source: "strong",
      filename: import_record.filename.presence || "strong_workouts.csv",
      status: "importing",
      source_weight_unit: source_weight_unit,
      source_timezone: source_timezone,
      file_checksum: @parsed[:checksum],
      total_workouts: summary[:total_workouts],
      import_summary: import_record.import_summary.merge(summary.stringify_keys)
    )

    @user.with_lock do
      # Prevent the same catalog entry from being created
      # by concurrent imports.
      Exercise.connection.execute(
        "LOCK TABLE exercises IN SHARE ROW EXCLUSIVE MODE"
      )

      exercise_ids = resolve_exercises!

      existing_keys = @user.workouts
        .where(source: "strong")
        .where.not(source_workout_key: nil)
        .pluck(:source_workout_key)
        .to_set

      new_workouts = @parsed[:workouts].reject do |workout|
        existing_keys.include?(workout[:source_workout_key])
      end

      new_workouts.each_slice(BATCH_SIZE) do |batch|
        import_batch!(
          batch,
          exercise_ids,
          import_record
        )
      end

      import_record.update!(
        status: "completed",
        imported_workouts: new_workouts.size,
        skipped_workouts: summary[:total_workouts] - new_workouts.size,
        exercise_mapping: exercise_ids,
        completed_at: Time.current
      )
    end

    import_record

  rescue StandardError
    if import_record&.persisted? && import_record.user_id == user.id && !import_record.completed?
      import_record.update_columns(
        status: "failed",
        error_message: "Import failed. Database changes rolled back."
      )
    end

    raise
  end

  private

  def validate_units!
    allowed_units = %w[lbs kg]

    unless allowed_units.include?(@source_weight_unit) &&
           allowed_units.include?(@storage_weight_unit)

      raise Error, "Weight units must be lbs or kg."
    end
  end

  def resolve_exercises!
    exercise_ids = {}

    @mapping[:mappings].each do |mapping|
      source_name = mapping[:source_name]

      exercise = Exercise.find_by(
        "LOWER(name) = ?",
        mapping[:target_name].downcase
      )

      if exercise.nil?
        unless mapping[:status] == "proposed_new"
          raise Error, "Exercise mapping is no longer valid."
        end

        exercise = Exercise.create!(
          name: mapping[:target_name],
          muscle_group: mapping[:muscle_group],
          equipment: mapping[:equipment]
        )
      end

      exercise_ids[source_name] = exercise.id
    end

    exercise_ids
  end

  def import_batch!(batch, exercise_ids, import_record)
    now = Time.current

    workout_attributes = batch.map do |workout|
      build_workout_attributes(
        workout,
        import_record,
        now
      )
    end

    inserted_workouts = Workout.insert_all!(
      workout_attributes,
      returning: %w[id source_workout_key]
    ).to_a

    workout_ids = inserted_workouts.to_h do |row|
      [
        row["source_workout_key"],
        row["id"]
      ]
    end

    movements = []

    batch.each do |workout|
      workout_id = workout_ids.fetch(
        workout[:source_workout_key]
      )

      movements.concat(
        build_movements(
          workout,
          workout_id,
          exercise_ids
        )
      )
    end

    return if movements.empty?

    movement_attributes = movements.map do |movement|
      movement[:attributes].merge(
        created_at: now,
        updated_at: now
      )
    end

    inserted_movements = WorkoutExercise.insert_all!(
      movement_attributes,
      returning: %w[id workout_id position]
    ).to_a

    movement_ids = inserted_movements.to_h do |row|
      [
        [row["workout_id"], row["position"]],
        row["id"]
      ]
    end

    set_attributes = movements.flat_map do |movement|
      attributes = movement[:attributes]

      movement_id = movement_ids.fetch(
        [
          attributes[:workout_id],
          attributes[:position]
        ]
      )

      movement[:sets].each_with_index.map do |set, index|
        set.merge(
          workout_exercise_id: movement_id,
          set_number: index + 1,
          created_at: now,
          updated_at: now
        )
      end
    end

    set_attributes.each_slice(1000) do |sets|
      ExerciseSet.insert_all!(
        sets,
        returning: false
      )
    end
  end

  def build_workout_attributes(workout, import_record, now)
    started_at = @zone.strptime(
      workout[:date],
      "%Y-%m-%d %H:%M:%S"
    )

    duration = workout[:duration_seconds].to_i

    reliable_duration =
      duration.positive? && duration < 14_400

    # Strong occasionally records implausibly long durations.
    # Keep the original duration, but avoid inventing a finish time.
    completed_at =
      if reliable_duration
        started_at + duration.seconds
      else
        started_at
      end

    {
      user_id: @user.id,
      routine_id: nil,
      workout_import_id: import_record.id,
      started_at: started_at,
      completed_at: completed_at,
      imported_name: workout[:name],
      session_note: workout[:workout_notes].join("\n"),
      source: "strong",
      source_workout_key: workout[:source_workout_key],
      source_duration: workout[:duration],

      source_data: {
        original_date: workout[:date],
        source_timezone: @source_timezone,
        source_weight_unit: @source_weight_unit,
        duration_reliable: reliable_duration,
        rows: workout[:rows].map { |row| row[:raw] }
      },

      created_at: now,
      updated_at: now
    }
  end

  def build_movements(workout, workout_id, exercise_ids)
    movements = []
    current_movement = nil

    workout[:rows].each do |row|
      if row[:set_kind] == "rest"
        attach_rest_timer(current_movement, row)
        next
      end

      source_name = row[:exercise_name]

      exercise_id = exercise_ids.fetch(source_name)

      if assisted_pullup_warmup?(row)
        exercise_id = Exercise.find_by!(
          name: "Assisted Pull-Up"
        ).id
      end

      if current_movement.nil? ||
         current_movement[:attributes][:source_exercise_name] != source_name ||
         current_movement[:attributes][:exercise_id] != exercise_id

        current_movement = {
          attributes: {
            workout_id: workout_id,
            exercise_id: exercise_id,
            source_exercise_name: source_name,
            position: movements.size + 1,
            note: nil
          },
          sets: []
        }

        movements << current_movement
      end

      set = parse_set(row)

      set[:weight] = convert_weight(set[:weight])

      current_movement[:sets] << set
    end

    movements
  end

  def assisted_pullup_warmup?(row)
    @assisted_pullup_warmups &&
      row[:exercise_name] == "Pull Up" &&
      row[:set_kind] == "warmup" &&
      decimal(row[:weight], "weight").positive?
  end

  def attach_rest_timer(movement, row)
    return unless movement
    return if movement[:sets].empty?

    unless movement[:attributes][:source_exercise_name] ==
           row[:exercise_name]
      return
    end

    set = movement[:sets].last

    rest = decimal(
      row[:seconds],
      "rest duration"
    ).round.to_i

    set[:rest_seconds] =
      set[:rest_seconds].to_i + rest
  end

  def parse_set(row)
    reps = decimal(row[:reps], "repetitions")
    weight = decimal(row[:weight], "weight")
    duration = decimal(row[:seconds], "duration")
    distance = decimal(row[:distance], "distance")

    unless reps == reps.to_i
      raise Error, "Fractional repetitions require review."
    end

    kind = row[:set_kind]

    if reps.zero?
      if duration.positive? || distance.positive?
        kind = "timed"
      else
        raise Error,
              "A set has no repetitions, duration or distance."
      end
    end

    rpe =
      if row[:rpe].present?
        decimal(row[:rpe], "RPE")
      end

    {
      weight: weight,
      reps: reps.to_i,
      completed: true,
      set_kind: kind,
      source_set_order: row[:set_order],
      duration_seconds: duration.positive? ? duration.round.to_i : nil,
      rest_seconds: nil,
      source_distance: distance.positive? ? distance : nil,
      rpe: rpe,
      note: row[:notes]
    }
  end

  def decimal(value, field)
    return BigDecimal("0") if value.blank?

    number = BigDecimal(value.to_s, exception: false)

    unless number && number.finite? && number >= 0
      raise Error, "Invalid #{field} value."
    end

    number
  end

  def convert_weight(weight)
    return weight if @source_weight_unit == @storage_weight_unit

    if @source_weight_unit == "kg"
      (weight * KG_TO_LBS).round(4)
    else
      (weight / KG_TO_LBS).round(4)
    end
  end
end
