class CreateStrengthGoals < ActiveRecord::Migration[8.1]
  def change
    create_table :strength_goals do |t|
      t.references :user, null: false, foreign_key: true
      t.references :exercise, null: false, foreign_key: true

      t.decimal :target_weight, null: false
      t.integer :target_reps, null: false

      t.datetime :archived_at

      t.timestamps
    end

    add_index :strength_goals,
              [:user_id, :exercise_id],
              unique: true,
              where: "archived_at IS NULL",
              name: "index_strength_goals_on_active_user_exercise"
  end
end
