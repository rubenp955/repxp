require "date"

class RoutineRecoveryService
  LOOKBACK_DAYS = 60
  MINIMUM_SESSIONS = 3
  CORE_FREQUENCY = 0.60
  MINIMUM_SIMILARITY = 0.55

  def self.call(workouts, exercise_mappings = [])
    new(workouts, exercise_mappings).recover
  end

  def initialize(workouts, exercise_mappings)
    @workouts = workouts

    @exercise_mappings = exercise_mappings.index_by do |mapping|
      mapping[:source_name]
    end
  end

  def recover
    return [] if @workouts.empty?

    latest_date = @workouts.map do |workout|
      DateTime.parse(workout[:date])
    end.max

    cutoff = latest_date - LOOKBACK_DAYS

    recent_workouts = @workouts.select do |workout|
      DateTime.parse(workout[:date]) >= cutoff
    end

    sessions = recent_workouts.map do |workout|
      build_session(workout)
    end

    sessions.reject! do |session|
      session[:exercises].empty?
    end

    groups = sessions.group_by do |session|
      normalize_name(session[:name])
    end

    recommendations = []

    groups.each_value do |group|
      cluster_sessions(group).each do |cluster|
        next if cluster.size < MINIMUM_SESSIONS

        recommendation = build_recommendation(cluster)

        if recommendation[:exercises].any?
          recommendations << recommendation
        end
      end
    end

    recommendations.sort_by do |routine|
      [-routine[:session_count], routine[:name]]
    end
  end

  private

  def normalize_name(name)
    name.to_s
        .downcase
        .gsub(/\b(workout|routine|day)\b/, "")
        .gsub(/[^a-z0-9]+/, " ")
        .strip
  end

  def build_session(workout)
    exercise_groups = {}
    timed_activities = []

    workout[:rows].each do |row|
      next if row[:set_kind] == "rest"
      next if row[:set_kind] == "warmup"

      reps = positive_reps(row[:reps])
      name = row[:exercise_name]

      if reps.nil?
        if row[:seconds].to_f > 0
          timed_activities << name
        end

        next
      end

      exercise_groups[name] ||= []

      exercise_groups[name] << {
        reps: reps,
        weight: row[:weight]
      }
    end

    {
      name: workout[:name],
      date: workout[:date],
      exercises: exercise_groups,
      timed_activities: timed_activities.uniq
    }
  end

  def positive_reps(value)
    number = Float(value, exception: false)

    return nil unless number
    return nil unless number.finite?
    return nil unless number.positive?
    return nil unless number == number.to_i

    number.to_i
  end

  def cluster_sessions(sessions)
    clusters = []

    sessions.sort_by { |s| s[:date] }.reverse_each do |session|
      candidates = clusters.map do |cluster|
        score = similarity(
          session[:exercises].keys,
          cluster.first[:exercises].keys
        )

        [cluster, score]
      end

      best_match = candidates.max_by do |candidate|
        candidate[1]
      end

      if best_match && best_match[1] >= MINIMUM_SIMILARITY
        best_match[0] << session
      else
        clusters << [session]
      end
    end

    clusters
  end

  def similarity(first, second)
    combined = first | second

    return 0.0 if combined.empty?

    (first & second).size.to_f / combined.size
  end

  def build_recommendation(sessions)
    latest_session = sessions.max_by do |session|
      session[:date]
    end

    exercise_names = sessions.flat_map do |session|
      session[:exercises].keys
    end.uniq

    core_exercises = []
    optional_exercises = []

    exercise_names.each do |exercise_name|
      appearances = sessions.filter_map do |session|
        session[:exercises][exercise_name]
      end

      frequency = appearances.size.to_f / sessions.size

      recommendation = build_exercise(
        exercise_name,
        appearances,
        frequency
      )

      if frequency >= CORE_FREQUENCY
        core_exercises << recommendation
      elsif appearances.size >= 2
        optional_exercises << recommendation
      end
    end

    latest_order = latest_session[:exercises].keys

    core_exercises.sort_by! do |exercise|
      latest_order.index(exercise[:source_name]) ||
        latest_order.size
    end

    core_exercises.each_with_index do |exercise, index|
      exercise[:position] = index + 1
    end

    optional_exercises.sort_by! do |exercise|
      -exercise[:frequency_percent]
    end

    {
      name: latest_session[:name],
      session_count: sessions.size,
      last_performed: latest_session[:date],
      lookback_days: LOOKBACK_DAYS,
      exercises: core_exercises,
      optional_exercises: optional_exercises,
      timed_activities: sessions.flat_map do |session|
        session[:timed_activities]
      end.uniq
    }
  end

  def build_exercise(name, appearances, frequency)
    mapping = @exercise_mappings[name] || {}

    set_counts = appearances.map(&:size)

    minimum_reps = appearances.map do |sets|
      sets.map { |set| set[:reps] }.min
    end

    maximum_reps = appearances.map do |sets|
      sets.map { |set| set[:reps] }.max
    end

    target_rep_min = median(minimum_reps)
    target_rep_max = median(maximum_reps)

    {
      source_name: name,
      exercise_id: mapping[:exercise_id],
      exercise_name: mapping[:target_name] || name,
      target_sets: median(set_counts),
      target_rep_min: target_rep_min,
      target_rep_max: [
        target_rep_max,
        target_rep_min
      ].max,
      appearances: appearances.size,
      frequency_percent: (frequency * 100).round
    }
  end

  def median(values)
    sorted = values.sort

    return 1 if sorted.empty?

    middle = sorted.size / 2

    if sorted.size.odd?
      sorted[middle]
    else
      (
        (sorted[middle - 1] + sorted[middle]) / 2.0
      ).round
    end
  end
end
