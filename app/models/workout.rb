# == Schema Information
#
# Table name: workouts
#
#  id                 :bigint           not null, primary key
#  completed_at       :datetime
#  imported_name      :string
#  session_note       :text
#  source             :string
#  source_data        :jsonb            not null
#  source_duration    :string
#  source_workout_key :string
#  started_at         :datetime
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  routine_id         :integer
#  user_id            :integer
#  workout_import_id  :bigint
#
# Indexes
#
#  index_workouts_on_import_identity    (user_id,source,source_workout_key) UNIQUE WHERE (source_workout_key IS NOT NULL)
#  index_workouts_on_workout_import_id  (workout_import_id)
#
# Foreign Keys
#
#  fk_rails_...  (workout_import_id => workout_imports.id) ON DELETE => nullify
#
class Workout < ApplicationRecord
  belongs_to :user
  belongs_to :routine, optional: true
  belongs_to :workout_import, optional: true

  has_many :workout_exercises, dependent: :destroy
  has_many :exercises, through: :workout_exercises

  validates :started_at, presence: true

  validate :completion_after_start
  validate :routine_belongs_to_user

  def imported?
    source.present?
  end

  def display_name
    if imported_name.present?
      imported_name
    else
      routine&.name || "Freestyle Workout"
    end
  end

  private

  def completion_after_start
    if started_at.present? &&
       completed_at.present? &&
       completed_at < started_at

      errors.add(
        :completed_at,
        "must be after the start time"
      )
    end
  end

  def routine_belongs_to_user
    if routine.present? && routine.user_id != user_id
      errors.add(
        :routine,
        "must belong to the same user"
      )
    end
  end
end
