class CreateRoutineExercises < ActiveRecord::Migration[8.1]
  def change
    create_table :routine_exercises do |t|
      t.integer :routine_id
      t.integer :exercise_id
      t.integer :position
      t.integer :target_sets
      t.integer :target_rep_min
      t.integer :target_rep_max

      t.timestamps
    end
  end
end
