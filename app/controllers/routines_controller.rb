class RoutinesController < ApplicationController
  before_action :authenticate_user!

  def index
    @routines = current_user.routines.includes(:routine_exercises).order(:name)
    @routine = Routine.new

    render template: "routine_templates/index"
  end

  def show
    @routine = current_user.routines.find(params[:id])

    prepare_show

    render template: "routine_templates/show"
  end

  def create
    @routine = current_user.routines.build(routine_params)

    if @routine.save
      redirect_to routine_path(@routine),
                  notice: "Routine created successfully!"
    else
      @routines = current_user.routines.includes(:routine_exercises).order(:name)

      render template: "routine_templates/index",
             status: :unprocessable_entity
    end
  end

  def update
    @routine = current_user.routines.find(params[:id])

    if @routine.update(routine_params)
      redirect_to routine_path(@routine),
                  notice: "Routine updated!",
                  status: :see_other
    else
      prepare_show

      render template: "routine_templates/show",
             status: :unprocessable_entity
    end
  end

  def destroy
    @routine = current_user.routines.find(params[:id])

    if @routine.destroy
      redirect_to routines_path,
                  notice: "Routine deleted. Your workout history has been preserved.",
                  status: :see_other
    else
      redirect_to routine_path(@routine),
                  alert: @routine.errors.full_messages.to_sentence,
                  status: :see_other
    end
  end

  def add_exercise
    @routine = current_user.routines.find(params[:id])

    saved = @routine.with_lock do
      @routine_exercise = @routine.routine_exercises.build(
        routine_exercise_params
      )

      @routine_exercise.position =
        @routine.routine_exercises.maximum(:position).to_i + 1

      @routine_exercise.save
    end

    if saved
      redirect_to routine_path(@routine),
                  notice: "Exercise added successfully!",
                  status: :see_other
    else
      prepare_show

      render template: "routine_templates/show",
             status: :unprocessable_entity
    end
  end

  private

  def prepare_show
    @routine_exercises = @routine.routine_exercises
      .includes(:exercise)
      .order(:position)

    @exercises = Exercise.order(:name)

    @routine_exercise ||= RoutineExercise.new(
      target_sets: 3,
      target_rep_min: 8,
      target_rep_max: 12
    )
  end

  def routine_params
    params.require(:routine).permit(:name)
  end

  def routine_exercise_params
    params.require(:routine_exercise).permit(
      :exercise_id,
      :target_sets,
      :target_rep_min,
      :target_rep_max
    )
  end
end
