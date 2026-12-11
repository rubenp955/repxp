class ExerciseSetsController < ApplicationController
  def index
    matching_exercise_sets = ExerciseSet.all

    @list_of_exercise_sets = matching_exercise_sets.order({ :created_at => :desc })

    render({ :template => "exercise_set_templates/index" })
  end

  def show
    the_id = params.fetch("path_id")

    matching_exercise_sets = ExerciseSet.where({ :id => the_id })

    @the_exercise_set = matching_exercise_sets.at(0)

    render({ :template => "exercise_set_templates/show" })
  end

  def create
    the_exercise_set = ExerciseSet.new
    the_exercise_set.workout_exercise_id = params.fetch("workout_exercise_id_param")
    the_exercise_set.set_number = params.fetch("set_number_param")
    the_exercise_set.weight = params.fetch("weight_param")
    the_exercise_set.reps = params.fetch("reps_param")
    the_exercise_set.completed = params.fetch("completed_param", false)

    if the_exercise_set.valid?
      the_exercise_set.save
      redirect_to("/exercise_sets", { :notice => "Exercise set created successfully." })
    else
      redirect_to("/exercise_sets", { :alert => the_exercise_set.errors.full_messages.to_sentence })
    end
  end

  def update
    the_id = params.fetch("path_id")
    the_exercise_set = ExerciseSet.where({ :id => the_id }).at(0)

    the_exercise_set.workout_exercise_id = params.fetch("workout_exercise_id_param")
    the_exercise_set.set_number = params.fetch("set_number_param")
    the_exercise_set.weight = params.fetch("weight_param")
    the_exercise_set.reps = params.fetch("reps_param")
    the_exercise_set.completed = params.fetch("completed_param", false)

    if the_exercise_set.valid?
      the_exercise_set.save
      redirect_to("/exercise_sets/#{the_exercise_set.id}", { :notice => "Exercise set updated successfully." } )
    else
      redirect_to("/exercise_sets/#{the_exercise_set.id}", { :alert => the_exercise_set.errors.full_messages.to_sentence })
    end
  end

  def destroy
    the_id = params.fetch("path_id")
    the_exercise_set = ExerciseSet.where({ :id => the_id }).at(0)

    the_exercise_set.destroy

    redirect_to("/exercise_sets", { :notice => "Exercise set deleted successfully." } )
  end
end
