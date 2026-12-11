# == Schema Information
#
# Table name: routines
#
#  id         :bigint           not null, primary key
#  name       :string
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  user_id    :integer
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
