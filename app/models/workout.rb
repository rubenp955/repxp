# == Schema Information
#
# Table name: workouts
#
#  id           :bigint           not null, primary key
#  completed_at :datetime
#  session_note :text
#  started_at   :datetime
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  routine_id   :integer
#  user_id      :integer
#
class Workout < ApplicationRecord
  # Direct associations
  belongs_to :user
  belongs_to :routine, optional: true
  has_many :workout_exercises, dependent: :destroy

  # Indirect associations
  has_many :exercises, through: :workout_exercises

  # Validations
  validates :started_at, presence: true

  validate :completion_after_start
  validate :routine_belongs_to_user

  private

  def completion_after_start
    if started_at.present? && completed_at.present? && completed_at < started_at
      errors.add(:completed_at, "must be after the start time")
    end
  end

  def routine_belongs_to_user
    if routine.present? && routine.user_id != user_id
      errors.add(:routine, "must belong to the same user")
    end
  end
end
