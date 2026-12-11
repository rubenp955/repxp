class AddWorkoutImportSupport < ActiveRecord::Migration[8.1]
  def change
    # Track each user's import and its progress.
    create_table :workout_imports do |t|
      t.references :user, null: false, foreign_key: true

      t.string :source, null: false, default: "strong"
      t.string :filename
      t.string :status, null: false, default: "pending"
      t.string :source_weight_unit
      t.string :source_timezone
      t.string :file_checksum

      t.integer :total_workouts, default: 0, null: false
      t.integer :imported_workouts, default: 0, null: false
      t.integer :skipped_workouts, default: 0, null: false

      t.text :raw_csv
      t.text :error_message

      t.jsonb :exercise_mapping, default: {}, null: false
      t.jsonb :import_summary, default: {}, null: false

      t.datetime :completed_at

      t.timestamps
    end

    add_index :workout_imports, [:user_id, :file_checksum]

    # Preserve the origin and original name of historical workouts.
    add_reference :workouts,
                  :workout_import,
                  foreign_key: { on_delete: :nullify }

    add_column :workouts, :source, :string
    add_column :workouts, :source_workout_key, :string
    add_column :workouts, :imported_name, :string
    add_column :workouts, :source_duration, :string
    add_column :workouts, :source_data, :jsonb,
               default: {}, null: false

    # Prevent the same historical workout from being imported twice.
    add_index :workouts,
              [:user_id, :source, :source_workout_key],
              unique: true,
              where: "source_workout_key IS NOT NULL",
              name: "index_workouts_on_import_identity"

    # Preserve original exercise names for accurate mapping.
    add_column :workout_exercises, :source_exercise_name, :string

    # Extend workout sets without affecting existing sets.
    add_column :exercise_sets, :set_kind, :string,
               default: "working", null: false

    add_column :exercise_sets, :source_set_order, :string
    add_column :exercise_sets, :rpe, :decimal
    add_column :exercise_sets, :duration_seconds, :integer
    add_column :exercise_sets, :rest_seconds, :integer
    add_column :exercise_sets, :source_distance, :decimal
    add_column :exercise_sets, :note, :text
  end
end
