class AddFirstAndLastNameToUsers < ActiveRecord::Migration[8.1]
  def up
    add_column :users, :first_name, :string
    add_column :users, :last_name, :string

    migration_user = Class.new(ActiveRecord::Base) do
      self.table_name = "users"
    end

    migration_user.reset_column_information

    migration_user.find_each do |user|
      first_name, last_name = user.name.to_s.strip.split(/\s+/, 2)

      user.update_columns(
        first_name: first_name,
        last_name: last_name
      )
    end
  end

  def down
    remove_column :users, :first_name
    remove_column :users, :last_name
  end
end
