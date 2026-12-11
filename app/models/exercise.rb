# == Schema Information
#
# Table name: exercises
#
#  id           :bigint           not null, primary key
#  equipment    :string
#  muscle_group :string
#  name         :string
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#
class Exercise < ApplicationRecord
  # Direct associations
  has_many :routine_exercises, dependent: :restrict_with_error
  has_many :workout_exercises, dependent: :restrict_with_error

  # Indirect associations
  has_many :routines, through: :routine_exercises
  has_many :workouts, through: :workout_exercises

  # Validations
  validates :name, presence: true, uniqueness: { case_sensitive: false }
  validates :muscle_group, presence: true
  validates :equipment, presence: true
end
