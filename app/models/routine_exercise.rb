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
  belongs_to :routine, optional: false
  belongs_to :exercise, optional: false

  validates :position, :target_sets, :target_rep_min, :target_rep_max,
            numericality: {
              only_integer: true,
              greater_than: 0
            }

  validates :target_rep_max,
            numericality: {
              greater_than_or_equal_to: :target_rep_min
            },
            if: -> { target_rep_min.present? }
end
