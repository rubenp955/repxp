class CreateExerciseSets < ActiveRecord::Migration[8.1]
  def change
    create_table :exercise_sets do |t|
      t.integer :workout_exercise_id
      t.integer :set_number
      t.decimal :weight
      t.integer :reps
      t.boolean :completed

      t.timestamps
    end
  end
end
