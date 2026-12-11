class StrengthGoalsController < ApplicationController
  before_action :authenticate_user!

  def create
    exercise = Exercise.find(params[:exercise_id])

    weight = BigDecimal(
      params[:target_weight].to_s,
      exception: false
    )

    reps = Integer(
      params[:target_reps].to_s,
      10,
      exception: false
    )

    if weight.nil? ||
       !weight.finite? ||
       !weight.positive? ||
       reps.nil? ||
       !reps.between?(1, 100)

      return redirect_to progress_path(
        exercise_id: exercise.id
      ), alert: "Enter a valid weight and repetition target."
    end

    if current_user.weight_unit == "kg"
      weight = weight / BigDecimal("0.45359237")
    end

    current_user.with_lock do
      existing_goal = current_user.strength_goals
        .active
        .find_by(exercise_id: exercise.id)

      unless existing_goal &&
             existing_goal.target_weight == weight &&
             existing_goal.target_reps == reps

        existing_goal&.update!(
          archived_at: Time.current
        )

        current_user.strength_goals.create!(
          exercise: exercise,
          target_weight: weight,
          target_reps: reps
        )
      end
    end

    redirect_to progress_path(
      exercise_id: exercise.id,
      metric: "goal_weight"
    ), notice: "Your strength goal has been saved.",
       status: :see_other
  end

  def destroy
    goal = current_user.strength_goals
      .active
      .find(params[:id])

    goal.update!(archived_at: Time.current)

    redirect_to progress_path(
      exercise_id: goal.exercise_id
    ), notice: "Goal removed.",
       status: :see_other
  end
end
