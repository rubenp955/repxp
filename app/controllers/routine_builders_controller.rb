class RoutineBuildersController < ApplicationController
  before_action :authenticate_user!

  rate_limit to: 5,
             within: 1.minute,
             by: -> { current_user.id },
             only: :preview,
             with: -> {
               redirect_to ai_routine_builder_path,
                           alert: "Please wait before generating another routine."
             }

  def new
    @description = ""
    @draft = nil

    load_exercise_groups
  end

  def preview
    @description = params[:description].to_s.strip

    @draft = RoutineDraftBuilder.call(@description)

    load_exercise_groups

    render :new

  rescue RoutineDraftBuilder::Error => error
    @error = error.message

    load_exercise_groups

    render :new, status: :unprocessable_entity
  end

  def create
    submitted = params.require(:routine).permit(
      :name,
      exercises: [
        :exercise_id,
        :requested_name,
        :target_sets,
        :target_rep_min,
        :target_rep_max,
        :position,
        :keep
      ]
    )

    rows = submitted[:exercises]&.to_h&.values || []

    @draft = {
      "name" => submitted[:name],
      "exercises" => rows,
      "assumptions" => []
    }

    @description = ""

    name = submitted[:name].to_s.strip

    if name.blank? || name.length > 120
      raise ArgumentError, "Please enter a valid routine name."
    end

    selected_rows = rows.select do |row|
      row["keep"] == "1"
    end

    unless selected_rows.length.between?(1, 25)
      raise ArgumentError, "Select between 1 and 25 exercises."
    end

    selected_rows = selected_rows.sort_by do |row|
      row["position"].to_i
    end

    routine = nil

    ActiveRecord::Base.transaction do
      routine = current_user.routines.create!(
        name: name
      )

      selected_rows.each_with_index do |row, index|
        exercise = Exercise.find_by(id: row["exercise_id"])

        unless exercise
          raise ArgumentError, "Please select an exercise for every included row."
        end

        sets = Integer(row["target_sets"].to_s, 10, exception: false)
        rep_min = Integer(row["target_rep_min"].to_s, 10, exception: false)
        rep_max = Integer(row["target_rep_max"].to_s, 10, exception: false)

        unless sets && sets.between?(1, 50) &&
               rep_min && rep_min.between?(1, 500) &&
               rep_max && rep_max.between?(rep_min, 500)

          raise ArgumentError, "Check the set and repetition targets."
        end

        routine.routine_exercises.create!(
          exercise: exercise,
          position: index + 1,
          target_sets: sets,
          target_rep_min: rep_min,
          target_rep_max: rep_max
        )
      end
    end

    redirect_to routine_path(routine),
                notice: "Your AI-generated routine has been saved!",
                status: :see_other

  rescue ArgumentError, ActiveRecord::RecordInvalid => error
    @error = error.message

    load_exercise_groups

    render :new, status: :unprocessable_entity
  end

  private

  def load_exercise_groups
    @exercise_groups = Exercise.order(:muscle_group, :name)
      .group_by { |exercise| exercise.muscle_group.presence || "Other" }
      .transform_values do |exercises|
        exercises.map { |exercise| [exercise.name, exercise.id] }
      end
  end
end
