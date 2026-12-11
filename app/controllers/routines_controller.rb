class RoutinesController < ApplicationController
  def index
    matching_routines = Routine.all

    @list_of_routines = matching_routines.order({ :created_at => :desc })

    render({ :template => "routine_templates/index" })
  end

  def show
    the_id = params.fetch("path_id")

    matching_routines = Routine.where({ :id => the_id })

    @the_routine = matching_routines.at(0)

    render({ :template => "routine_templates/show" })
  end

  def create
    the_routine = Routine.new
    the_routine.user_id = params.fetch("user_id_param")
    the_routine.name = params.fetch("name_param")

    if the_routine.valid?
      the_routine.save
      redirect_to("/routines", { :notice => "Routine created successfully." })
    else
      redirect_to("/routines", { :alert => the_routine.errors.full_messages.to_sentence })
    end
  end

  def update
    the_id = params.fetch("path_id")
    the_routine = Routine.where({ :id => the_id }).at(0)

    the_routine.user_id = params.fetch("user_id_param")
    the_routine.name = params.fetch("name_param")

    if the_routine.valid?
      the_routine.save
      redirect_to("/routines/#{the_routine.id}", { :notice => "Routine updated successfully." } )
    else
      redirect_to("/routines/#{the_routine.id}", { :alert => the_routine.errors.full_messages.to_sentence })
    end
  end

  def destroy
    the_id = params.fetch("path_id")
    the_routine = Routine.where({ :id => the_id }).at(0)

    the_routine.destroy

    redirect_to("/routines", { :notice => "Routine deleted successfully." } )
  end
end
