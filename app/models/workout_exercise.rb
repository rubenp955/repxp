# == Schema Information
#
# Table name: workout_exercises
#
#  id                   :bigint           not null, primary key
#  note                 :text
#  position             :integer
#  source_exercise_name :string
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  exercise_id          :integer
#  workout_id           :integer
#
class WorkoutExercise < ApplicationRecord
  # Direct associations
  belongs_to :exercise
  belongs_to :workout
  has_many :exercise_sets, dependent: :destroy

  # Validations
  validates :position, numericality: { only_integer: true, greater_than: 0 }
  validates :position, uniqueness: { scope: :workout_id }
end
