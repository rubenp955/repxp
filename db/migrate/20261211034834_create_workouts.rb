class CreateWorkouts < ActiveRecord::Migration[8.1]
  def change
    create_table :workouts do |t|
      t.integer :user_id
      t.integer :routine_id
      t.datetime :started_at
      t.datetime :completed_at
      t.text :session_note

      t.timestamps
    end
  end
end
