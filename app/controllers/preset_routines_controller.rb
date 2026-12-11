class PresetRoutinesController < ApplicationController
  before_action :authenticate_user!

  def index
    @programs = PresetRoutineLibrary.all

    @catalog = Exercise
      .where(name: PresetRoutineLibrary.exercise_names)
      .index_by(&:name)

    @followed_sessions = current_user.routines
      .where.not(preset_program_key: nil)
      .pluck(:preset_program_key, :preset_session_index)
  end

  def create
    program = PresetRoutineLibrary.find(params[:program_key])

    unless program
      redirect_to preset_routines_path,
                  alert: "Training program not found."
      return
    end

    sessions = program[:sessions].each_with_index.to_a

    if params[:session_index].present?
      index = Integer(
        params[:session_index].to_s,
        10,
        exception: false
      )

      unless index && index.between?(0, sessions.length - 1)
        redirect_to preset_routines_path,
                    alert: "Workout template not found."
        return
      end

      sessions = [sessions[index]]
    end

    exercise_names = sessions.flat_map do |session, index|
      session[:exercises].map(&:first)
    end.uniq

    catalog = Exercise
      .where(name: exercise_names)
      .index_by(&:name)

    missing = exercise_names - catalog.keys

    if missing.any?
      redirect_to preset_routines_path,
                  alert: "Missing exercises: #{missing.join(', ')}"
      return
    end

    created_count = 0

    current_user.with_lock do
      sessions.each do |session, session_index|

        existing = current_user.routines.find_by(
          preset_program_key: program[:key],
          preset_session_index: session_index
        )

        next if existing.present?

        base_name = "#{program[:name]} — #{session[:name]}"

        routine = current_user.routines.create!(
          name: unique_routine_name(base_name),
          preset_program_key: program[:key],
          preset_session_index: session_index
        )

        session[:exercises].each_with_index do |exercise_data, position|

          exercise_name, sets, rep_min, rep_max = exercise_data

          routine.routine_exercises.create!(
            exercise: catalog.fetch(exercise_name),
            position: position + 1,
            target_sets: sets,
            target_rep_min: rep_min,
            target_rep_max: rep_max
          )

        end

        created_count += 1

      end
    end

    if created_count.zero?
      message = "You are already following these workouts."
    else
      message = "Program updated! Find your workouts under Followed Programs."
    end

    redirect_to routines_path,
                notice: message,
                status: :see_other

  rescue ActiveRecord::RecordInvalid => error
    redirect_to preset_routines_path,
                alert: error.record.errors.full_messages.to_sentence,
                status: :see_other
  end

  private

  def unique_routine_name(base_name)
    name = base_name
    suffix = 2

    while current_user.routines.exists?(name: name)
      name = "#{base_name} (#{suffix})"
      suffix += 1
    end

    name
  end
end
