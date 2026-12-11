# == Schema Information
#
# Table name: strength_goals
#
#  id            :bigint           not null, primary key
#  archived_at   :datetime
#  target_reps   :integer          not null
#  target_weight :decimal(, )      not null
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  exercise_id   :bigint           not null
#  user_id       :bigint           not null
#
# Indexes
#
#  index_strength_goals_on_active_user_exercise  (user_id,exercise_id) UNIQUE WHERE (archived_at IS NULL)
#  index_strength_goals_on_exercise_id           (exercise_id)
#  index_strength_goals_on_user_id               (user_id)
#
# Foreign Keys
#
#  fk_rails_...  (exercise_id => exercises.id)
#  fk_rails_...  (user_id => users.id)
#
class StrengthGoal < ApplicationRecord
  belongs_to :user
  belongs_to :exercise

  scope :active, -> {
    where(archived_at: nil)
  }

  validates :target_weight,
            numericality: {
              greater_than: 0
            }

  validates :target_reps,
            numericality: {
              only_integer: true,
              greater_than: 0,
              less_than_or_equal_to: 100
            }

  def active?
    archived_at.nil?
  end
end
