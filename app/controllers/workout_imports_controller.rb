class WorkoutImportsController < ApplicationController
  before_action :authenticate_user!

  def new
  end

  def create
    uploaded_file = params[:csv_file]

    unless uploaded_file.respond_to?(:read)
      flash.now[:alert] = "Please select a CSV file."
      return render :new, status: :unprocessable_entity
    end

    source_weight_unit = params[:source_weight_unit]
    source_timezone = params[:source_timezone]

    unless %w[lbs kg].include?(source_weight_unit)
      flash.now[:alert] = "Choose the original weight unit."
      return render :new, status: :unprocessable_entity
    end

    unless Time.find_zone(source_timezone)
      flash.now[:alert] = "Choose a valid timezone."
      return render :new, status: :unprocessable_entity
    end

    raw_csv = uploaded_file.read(
      StrongCsvParser::MAX_FILE_SIZE + 1
    )

    parsed = StrongCsvParser.call(raw_csv)

    mapping = StrongExerciseMapper.call(
      parsed[:exercise_names]
    )

    summary = StrongWorkoutImporter.preview(raw_csv)

    recommendations = RoutineRecoveryService.call(
      parsed[:workouts],
      mapping[:mappings]
    )

    workout_import = current_user.workout_imports.create!(
      source: "strong",
      filename: File.basename(uploaded_file.original_filename),
      status: "reviewing",
      source_weight_unit: source_weight_unit,
      source_timezone: source_timezone,
      file_checksum: parsed[:checksum],
      total_workouts: summary[:total_workouts],
      raw_csv: raw_csv.force_encoding("UTF-8"),

      exercise_mapping: {
        preview: mapping[:mappings]
      },

      import_summary: summary.merge(
        routine_recommendations: recommendations,
        assisted_pullup_warmups: nil,
        pullup_review_required: pullup_review_required?(parsed)
      )
    )

    redirect_to workout_import_path(workout_import),
      notice: "Your workout history is ready for review.",
      status: :see_other

  rescue StrongCsvParser::Error,
         StrongWorkoutImporter::Error => error

    flash.now[:alert] = error.message

    render :new, status: :unprocessable_entity
  end

  def show
    @workout_import = current_user.workout_imports.find(
      params[:id]
    )

    @summary = @workout_import.import_summary

    @mappings = @workout_import.exercise_mapping.fetch(
      "preview",
      []
    )

    @recommendations = @summary.fetch(
      "routine_recommendations",
      []
    )

    @pullup_review_required =
      if @workout_import.status == "reviewing"
        needs_pullup_review?(@workout_import)
      else
        false
      end
  end

  def confirm
    workout_import = current_user.workout_imports.find(
      params[:id]
    )

    queued = workout_import.with_lock do
      unless workout_import.status == "reviewing"
        next false
      end

      summary = workout_import.import_summary

      if summary["unresolved_exercises"].to_i.positive?
        raise StrongWorkoutImporter::Error,
          "Resolve unmatched exercises before importing."
      end

      approved = params[:approve_new_exercises] == "1"

      if summary["proposed_new_exercises"].to_i.positive? &&
         !approved

        raise StrongWorkoutImporter::Error,
          "Please approve the proposed exercise additions."
      end

      assisted = false

      if needs_pullup_review?(workout_import)
        unless %w[assisted weighted].include?(
          params[:pullup_warmup_type]
        )

          raise StrongWorkoutImporter::Error,
            "Please confirm how the pull-up warmups were performed."
        end

        assisted =
          params[:pullup_warmup_type] == "assisted"
      end

      workout_import.update!(
        status: "importing",

        import_summary: summary.merge(
          "approve_new_exercises" => approved,
          "assisted_pullup_warmups" => assisted
        )
      )

      true
    end

    if queued
      begin
        job = StrongWorkoutImportJob.perform_later(
          workout_import.id
        )

        unless job
          raise "Job could not be enqueued"
        end

      rescue StandardError
        workout_import.with_lock do
          if workout_import.importing?
            workout_import.update!(status: "reviewing")
          end
        end

        return redirect_to workout_import_path(workout_import),
          alert: "Could not start the import. Please try again.",
          status: :see_other
      end
    end

    redirect_to workout_import_path(workout_import),
      status: :see_other

  rescue StrongWorkoutImporter::Error => error
    redirect_to workout_import_path(workout_import),
      alert: error.message,
      status: :see_other
  end

  private

  def needs_pullup_review?(workout_import)
    summary = workout_import.import_summary

    if summary.key?("pullup_review_required")
      return summary["pullup_review_required"]
    end

    parsed = StrongCsvParser.call(
      workout_import.raw_csv
    )

    pullup_review_required?(parsed)
  end

  def pullup_review_required?(parsed)
    parsed[:workouts].any? do |workout|
      workout[:rows].any? do |row|
        row[:exercise_name] == "Pull Up" &&
          row[:set_kind] == "warmup" &&
          row[:weight].to_f.positive?
      end
    end
  end
end
