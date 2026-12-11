class AddPresetOriginToRoutines < ActiveRecord::Migration[8.1]
  def change
    add_column :routines, :preset_program_key, :string
    add_column :routines, :preset_session_index, :integer

    add_index :routines,
              [:user_id, :preset_program_key, :preset_session_index],
              unique: true,
              name: "index_routines_on_user_and_preset_session"
  end
end
