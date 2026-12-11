class CreateRoutines < ActiveRecord::Migration[8.1]
  def change
    create_table :routines do |t|
      t.integer :user_id
      t.string :name

      t.timestamps
    end
  end
end
