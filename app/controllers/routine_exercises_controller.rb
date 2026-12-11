class RoutineExercisesController < ApplicationController
  before_action :authenticate_user!

  def update
    routine = current_user.routines.find(params[:routine_id])

    routine_exercise = routine.routine_exercises.find(params[:id])

    if routine_exercise.update(routine_exercise_params)
      redirect_to routine_path(routine),
                  notice: "Exercise targets updated!",
                  status: :see_other
    else
      redirect_to routine_path(routine),
                  alert: routine_exercise.errors.full_messages.to_sentence,
                  status: :see_other
    end
  end

  def destroy
    routine = current_user.routines.find(params[:routine_id])

    routine.with_lock do
      routine_exercise = routine.routine_exercises.find(params[:id])

      routine_exercise.destroy!

      routine.routine_exercises.order(:position).each_with_index do |exercise, index|
        exercise.update!(position: index + 1)
      end
    end

    redirect_to routine_path(routine),
                notice: "Exercise removed from routine.",
                status: :see_other
  end

  private

  def routine_exercise_params
    params.require(:routine_exercise).permit(
      :target_sets,
      :target_rep_min,
      :target_rep_max
    )
  end
end
