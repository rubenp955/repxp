# == Schema Information
#
# Table name: exercise_sets
#
#  id                  :bigint           not null, primary key
#  completed           :boolean
#  duration_seconds    :integer
#  note                :text
#  reps                :integer
#  rest_seconds        :integer
#  rpe                 :decimal(, )
#  set_kind            :string           default("working"), not null
#  set_number          :integer
#  source_distance     :decimal(, )
#  source_set_order    :string
#  weight              :decimal(, )
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  workout_exercise_id :integer
#
class ExerciseSet < ApplicationRecord
  belongs_to :workout_exercise

  attribute :completed, :boolean, default: false

  attribute :set_kind, :string, default: "working"

  validates :set_number,
            numericality: {
              only_integer: true,
              greater_than: 0
            }

  validates :set_number,
            uniqueness: {
              scope: :workout_exercise_id
            }

  validates :set_kind,
            inclusion: {
              in: %w[working warmup failure drop timed]
            }

  validates :weight,
            numericality: {
              greater_than_or_equal_to: 0
            },
            allow_nil: true

  validates :reps,
            numericality: {
              only_integer: true,
              greater_than_or_equal_to: 0
            },
            allow_nil: true

  validates :reps,
            numericality: {
              greater_than: 0
            },
            unless: :timed?,
            allow_nil: true

  validates :weight, :reps,
            presence: true,
            if: -> { completed? && !timed? }

  validate :valid_timed_activity

  scope :working_sets, -> {
    where(set_kind: %w[working failure drop])
  }

  def warmup?
    set_kind == "warmup"
  end

  def timed?
    set_kind == "timed"
  end

  def working?
    %w[working failure drop].include?(set_kind)
  end

  def training_volume
    return 0 unless completed?
    return 0 unless working?

    weight.to_d * reps.to_i
  end

  private

  def valid_timed_activity
    return unless timed? && completed?

    unless duration_seconds.to_i.positive? ||
           source_distance.to_d.positive?

      errors.add(
        :base,
        "A timed activity must have a duration or distance."
      )
    end
  end
end
