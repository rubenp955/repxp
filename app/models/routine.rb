# == Schema Information
#
# Table name: routines
#
#  id                   :bigint           not null, primary key
#  name                 :string
#  preset_program_key   :string
#  preset_session_index :integer
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  user_id              :integer
#
# Indexes
#
#  index_routines_on_user_and_preset_session  (user_id,preset_program_key,preset_session_index) UNIQUE
#
class Routine < ApplicationRecord
  # Direct associations
  belongs_to :user
  has_many :workouts, dependent: :nullify
  has_many :routine_exercises, dependent: :destroy

  # Indirect associations
  has_many :exercises, through: :routine_exercises

  # Validations
  validates :name, presence: true,
                   uniqueness: { scope: :user_id, case_sensitive: false }
end
