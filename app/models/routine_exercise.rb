# == Schema Information
#
# Table name: routine_exercises
#
#  id             :bigint           not null, primary key
#  position       :integer
#  target_rep_max :integer
#  target_rep_min :integer
#  target_sets    :integer
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  exercise_id    :integer
#  routine_id     :integer
#
class RoutineExercise < ApplicationRecord
  # Direct associations
  belongs_to :routine
  belongs_to :exercise

  # Validations
  validates :position, numericality: { only_integer: true, greater_than: 0 }
  validates :target_sets, numericality: { only_integer: true, greater_than: 0 }
  validates :target_rep_min, numericality: { only_integer: true, greater_than: 0 }
  validates :target_rep_max, numericality: { only_integer: true, greater_than_or_equal_to: :target_rep_min }
end
