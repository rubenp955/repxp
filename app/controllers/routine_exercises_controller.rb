class RoutineExercisesController < ApplicationController
  def index
    matching_routine_exercises = RoutineExercise.all

    @list_of_routine_exercises = matching_routine_exercises.order({ :created_at => :desc })

    render({ :template => "routine_exercise_templates/index" })
  end

  def show
    the_id = params.fetch("path_id")

    matching_routine_exercises = RoutineExercise.where({ :id => the_id })

    @the_routine_exercise = matching_routine_exercises.at(0)

    render({ :template => "routine_exercise_templates/show" })
  end

  def create
    the_routine_exercise = RoutineExercise.new
    the_routine_exercise.routine_id = params.fetch("routine_id_param")
    the_routine_exercise.exercise_id = params.fetch("exercise_id_param")
    the_routine_exercise.position = params.fetch("position_param")
    the_routine_exercise.target_sets = params.fetch("target_sets_param")
    the_routine_exercise.target_rep_min = params.fetch("target_rep_min_param")
    the_routine_exercise.target_rep_max = params.fetch("target_rep_max_param")

    if the_routine_exercise.valid?
      the_routine_exercise.save
      redirect_to("/routine_exercises", { :notice => "Routine exercise created successfully." })
    else
      redirect_to("/routine_exercises", { :alert => the_routine_exercise.errors.full_messages.to_sentence })
    end
  end

  def update
    the_id = params.fetch("path_id")
    the_routine_exercise = RoutineExercise.where({ :id => the_id }).at(0)

    the_routine_exercise.routine_id = params.fetch("routine_id_param")
    the_routine_exercise.exercise_id = params.fetch("exercise_id_param")
    the_routine_exercise.position = params.fetch("position_param")
    the_routine_exercise.target_sets = params.fetch("target_sets_param")
    the_routine_exercise.target_rep_min = params.fetch("target_rep_min_param")
    the_routine_exercise.target_rep_max = params.fetch("target_rep_max_param")

    if the_routine_exercise.valid?
      the_routine_exercise.save
      redirect_to("/routine_exercises/#{the_routine_exercise.id}", { :notice => "Routine exercise updated successfully." } )
    else
      redirect_to("/routine_exercises/#{the_routine_exercise.id}", { :alert => the_routine_exercise.errors.full_messages.to_sentence })
    end
  end

  def destroy
    the_id = params.fetch("path_id")
    the_routine_exercise = RoutineExercise.where({ :id => the_id }).at(0)

    the_routine_exercise.destroy

    redirect_to("/routine_exercises", { :notice => "Routine exercise deleted successfully." } )
  end
end
