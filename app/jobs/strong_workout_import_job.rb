class StrongWorkoutImportJob < ApplicationJob
  queue_as :default

  def perform(import_id)
    workout_import = WorkoutImport.find(import_id)

    return unless workout_import.importing?

    StrongWorkoutImporter.call(
      user: workout_import.user,
      raw_csv: workout_import.raw_csv,
      source_weight_unit: workout_import.source_weight_unit,
      source_timezone: workout_import.source_timezone,
      storage_weight_unit: "lbs",

      approve_new_exercises:
        workout_import.import_summary["approve_new_exercises"] == true,

      assisted_pullup_warmups:
        workout_import.import_summary["assisted_pullup_warmups"] == true,

      import_record: workout_import
    )

    workout_import.reload

    if workout_import.completed?
      workout_import.update!(raw_csv: nil)
    end

  rescue StandardError => error
    if workout_import&.persisted?
      workout_import.reload

      unless workout_import.completed?
        workout_import.update!(
          status: "failed",
          error_message: "The import could not be completed."
        )
      end
    end

    Rails.logger.error(
      "Strong import #{import_id} failed: #{error.class}"
    )

    raise
  end
end
