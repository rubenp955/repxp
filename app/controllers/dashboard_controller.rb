class DashboardController < ApplicationController
  before_action :authenticate_user!

  def index
    completed_workouts = current_user.workouts
                                     .where.not(completed_at: nil)

    @total_workouts = completed_workouts.count

    completed_sets = ExerciseSet
      .working_sets
      .joins(workout_exercise: [:workout, :exercise])
      .where(workouts: { user_id: current_user.id })
      .where.not(workouts: { completed_at: nil })
      .where(completed: true)

    lifting_sets = completed_sets
      .where("LOWER(exercises.name) NOT LIKE ?", "%assisted%")

    @total_sets = completed_sets.count

    @total_reps = completed_sets.sum(:reps)

    @total_volume = lifting_sets.sum(
      "exercise_sets.weight * exercise_sets.reps"
    )

    @xp = @total_workouts * 100
    @level = (@xp / 500) + 1
    @level_progress = @xp % 500

    @recent_workouts = completed_workouts
      .includes(:routine)
      .order(started_at: :desc)
      .limit(5)

    @personal_records = lifting_sets
      .where("exercise_sets.weight > 0")
      .group("exercises.name")
      .maximum(:weight)

    @weight_unit =
      current_user.weight_unit == "kg" ? "kg" : "lbs"

    @weight_multiplier =
      @weight_unit == "kg" ? 0.45359237 : 1.0
  end
end
