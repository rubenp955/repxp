require "csv"
require "digest"
require "date"

class StrongCsvParser
  class Error < StandardError; end

  MAX_FILE_SIZE = 10.megabytes
  MAX_ROWS = 150_000

  REQUIRED_HEADERS = [
    "Date",
    "Workout Name",
    "Duration",
    "Exercise Name",
    "Set Order",
    "Weight",
    "Reps",
    "Distance",
    "Seconds",
    "Notes",
    "Workout Notes"
  ].freeze

  def self.call(raw_csv)
    new(raw_csv).parse
  end

  def initialize(raw_csv)
    @raw_csv = raw_csv.to_s
  end

  def parse
    validate_file!

    content = @raw_csv.dup.force_encoding("UTF-8")

    unless content.valid_encoding?
      raise Error, "CSV must use UTF-8 encoding."
    end

    content = content.sub(/\A\uFEFF/, "")

    table = CSV.parse(
      content,
      headers: true,
      skip_blanks: true
    )

    validate_headers!(table.headers)

    if table.empty?
      raise Error, "The CSV contains no workout data."
    end

    if table.size > MAX_ROWS
      raise Error, "The CSV contains too many rows."
    end

    grouped_workouts = {}
    exercise_names = []

    working_sets = 0
    warmup_sets = 0
    rest_timers = 0

    table.each_with_index do |row, index|
      data = row.to_h

      date = data["Date"].to_s.strip
      workout_name = data["Workout Name"].to_s.strip
      exercise_name = data["Exercise Name"].to_s.strip
      set_order = data["Set Order"].to_s.strip

      validate_row!(
        date,
        workout_name,
        exercise_name,
        set_order,
        index + 2
      )

      workout_key = Digest::SHA256.hexdigest(
        ["strong", date, workout_name].join("\u001F")
      )

      grouped_workouts[workout_key] ||= {
        source_workout_key: workout_key,
        date: date,
        name: workout_name,
        duration: data["Duration"],
        duration_seconds: parse_duration(data["Duration"]),
        workout_notes: [],
        exercises: [],
        rows: []
      }

      workout = grouped_workouts[workout_key]

      note = data["Workout Notes"].to_s.strip

      if note.present?
        workout[:workout_notes] << note
        workout[:workout_notes].uniq!
      end

      exercise_names << exercise_name

      unless workout[:exercises].include?(exercise_name)
        workout[:exercises] << exercise_name
      end

      set_kind =
        case set_order.downcase
        when "rest timer"
          rest_timers += 1
          "rest"
        when "w"
          warmup_sets += 1
          "warmup"
        when "f"
          working_sets += 1
          "failure"
        when "d"
          working_sets += 1
          "drop"
        else
          working_sets += 1
          "working"
        end

      workout[:rows] << {
        exercise_name: exercise_name,
        set_order: set_order,
        set_kind: set_kind,
        weight: data["Weight"],
        reps: data["Reps"],
        distance: data["Distance"],
        seconds: data["Seconds"],
        notes: data["Notes"],
        workout_notes: data["Workout Notes"],
        rpe: data["RPE"],
        raw: data
      }
    end

    workouts = grouped_workouts.values.sort_by do |workout|
      workout[:date]
    end

    {
      checksum: Digest::SHA256.hexdigest(@raw_csv),

      summary: {
        total_workouts: workouts.size,
        total_rows: table.size,
        total_sets: working_sets + warmup_sets,
        working_sets: working_sets,
        warmup_sets: warmup_sets,
        rest_timers: rest_timers,
        unique_exercises: exercise_names.uniq.size,
        first_workout: workouts.first[:date],
        last_workout: workouts.last[:date],
        long_duration_workouts: workouts.count do |workout|
          workout[:duration_seconds].to_i >= 14_400
        end
      },

      exercise_names: exercise_names.uniq.sort,
      workouts: workouts
    }

  rescue CSV::MalformedCSVError => e
    raise Error, "Invalid CSV format: #{e.message}"
  end

  private

  def validate_file!
    if @raw_csv.empty?
      raise Error, "The uploaded file is empty."
    end

    if @raw_csv.bytesize > MAX_FILE_SIZE
      raise Error, "The CSV exceeds the 10 MB file limit."
    end
  end

  def validate_headers!(headers)
    missing_headers = REQUIRED_HEADERS - headers

    if missing_headers.any?
      raise Error,
            "Missing CSV columns: #{missing_headers.join(', ')}"
    end

    if headers.uniq.size != headers.size
      raise Error, "The CSV contains duplicate column names."
    end
  end

  def validate_row!(date, workout_name, exercise_name, set_order, line)
    if date.blank? || workout_name.blank? || exercise_name.blank?
      raise Error, "Required workout information missing on row #{line}."
    end

    unless date.match?(/\A\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}\z/)
      raise Error, "Invalid workout date on row #{line}."
    end

    begin
      DateTime.strptime(date, "%Y-%m-%d %H:%M:%S")
    rescue ArgumentError
      raise Error, "Invalid workout date on row #{line}."
    end

    valid_order =
      set_order.match?(/\A[1-9]\d*\z/) ||
      %w[w f d].include?(set_order.downcase) ||
      set_order.downcase == "rest timer"

    unless valid_order
      raise Error, "Unrecognized set order on row #{line}: #{set_order}"
    end
  end

  def parse_duration(value)
    duration = value.to_s.strip.downcase

    return nil if duration.empty?

    unless duration.match?(
      /\A(?:\d+h\s*)?(?:\d+m\s*)?(?:\d+s\s*)?\z/
    )
      return nil
    end

    hours = duration[/(\d+)h/, 1].to_i
    minutes = duration[/(\d+)m/, 1].to_i
    seconds = duration[/(\d+)s/, 1].to_i

    (hours * 3600) + (minutes * 60) + seconds
  end
end
