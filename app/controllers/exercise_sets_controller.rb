class ExerciseSetsController < ApplicationController
  before_action :authenticate_user!

  def update
    workout = current_user.workouts.find(params[:workout_id])

    exercise_set = ExerciseSet
      .joins(:workout_exercise)
      .where(workout_exercises: { workout_id: workout.id })
      .find(params[:id])

    if workout.completed_at.present?
      redirect_to workout_path(workout),
                  alert: "This workout has already been completed.",
                  status: :see_other
      return
    end

    weight = BigDecimal(exercise_set_params[:weight].to_s, exception: false)
    reps = Integer(exercise_set_params[:reps].to_s, 10, exception: false)

    if weight.nil? || !weight.finite? || weight.negative? || reps.nil? || reps < 1
      redirect_to workout_path(workout),
                  alert: "Enter a valid weight and number of repetitions.",
                  status: :see_other
      return
    end

    if current_user.weight_unit == "kg"
      weight = weight / BigDecimal("0.45359237")
    end

    already_completed = exercise_set.completed?

    if exercise_set.update(
      weight: weight,
      reps: reps,
      completed: true
    )
      unless already_completed
        flash[:rest_started_at] = (Time.current.to_f * 1000).to_i
      end

      redirect_to workout_path(workout),
                  notice: "Set saved!",
                  status: :see_other
    else
      redirect_to workout_path(workout),
                  alert: exercise_set.errors.full_messages.to_sentence,
                  status: :see_other
    end
  end

  private

  def exercise_set_params
    params.require(:exercise_set).permit(:weight, :reps)
  end
end
