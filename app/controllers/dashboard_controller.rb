class DashboardController < ApplicationController
  before_action :authenticate_user!

  def index
    completed_workouts = current_user.workouts.where.not(completed_at: nil)

    @total_workouts = completed_workouts.count

    completed_sets = ExerciseSet
      .joins(workout_exercise: [:workout, :exercise])
      .where(workouts: { user_id: current_user.id })
      .where.not(workouts: { completed_at: nil })
      .where(completed: true)

    @total_sets = completed_sets.count
    @total_reps = completed_sets.sum(:reps)
    @total_volume = completed_sets.sum("exercise_sets.weight * exercise_sets.reps")

    @xp = @total_workouts * 100
    @level = (@xp / 500) + 1
    @level_progress = @xp % 500

    @recent_workouts = completed_workouts
      .includes(:routine)
      .order(completed_at: :desc)
      .limit(5)

    @personal_records = completed_sets
      .group("exercises.name")
      .maximum(:weight)

    @weight_unit = current_user.weight_unit == "kg" ? "kg" : "lbs"
    @weight_multiplier = @weight_unit == "kg" ? 0.45359237 : 1
  end
end
