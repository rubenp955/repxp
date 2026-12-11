# == Schema Information
#
# Table name: exercise_sets
#
#  id                  :bigint           not null, primary key
#  completed           :boolean
#  reps                :integer
#  set_number          :integer
#  weight              :decimal(, )
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  workout_exercise_id :integer
#
class ExerciseSet < ApplicationRecord
  # Direct association
  belongs_to :workout_exercise

  # Default values
  attribute :completed, :boolean, default: false

  # Validations
  validates :set_number, numericality: { only_integer: true, greater_than: 0 }
  validates :set_number, uniqueness: { scope: :workout_exercise_id }

  validates :weight, numericality: { greater_than_or_equal_to: 0 }, allow_nil: true
  validates :reps, numericality: { only_integer: true, greater_than: 0 }, allow_nil: true

  validates :weight, :reps, presence: true, if: :completed?
end
