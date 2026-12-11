class WorkoutsController < ApplicationController
  before_action :authenticate_user!

  def index
    @active_workouts = current_user.workouts
      .where(completed_at: nil)
      .includes(:routine, workout_exercises: :exercise_sets)
      .order(started_at: :desc)

    @completed_workouts = current_user.workouts
      .where.not(completed_at: nil)
      .includes(:routine, workout_exercises: :exercise_sets)
      .order(started_at: :desc)

    @workouts = @completed_workouts

    @weight_unit =
      current_user.weight_unit == "kg" ? "kg" : "lbs"

    @weight_multiplier =
      @weight_unit == "kg" ? 0.45359237 : 1.0

    render "workout_templates/index"
  end

  def create
    routine = current_user.routines.find(params[:routine_id])

    if routine.routine_exercises.empty?
      redirect_to routine_path(routine),
        alert: "Add at least one exercise before starting a workout."
      return
    end

    workout = nil

    ActiveRecord::Base.transaction do
      workout = current_user.workouts.create!(
        routine: routine,
        started_at: Time.current
      )

      routine.routine_exercises.order(:position).each do |routine_exercise|
        workout_exercise = workout.workout_exercises.create!(
          exercise: routine_exercise.exercise,
          position: routine_exercise.position
        )

        routine_exercise.target_sets.to_i.times do |index|
          workout_exercise.exercise_sets.create!(
            set_number: index + 1,
            set_kind: "working",
            completed: false
          )
        end
      end
    end

    redirect_to workout_path(workout),
      notice: "Workout started. Let's get to work!",
      status: :see_other

  rescue ActiveRecord::RecordInvalid => error
    redirect_to routine_path(routine),
      alert: error.record.errors.full_messages.to_sentence,
      status: :see_other
  end

  def show
    @workout = current_user.workouts.find(params[:id])

    @workout_exercises = @workout.workout_exercises
      .includes(:exercise, :exercise_sets)
      .order(:position)

    @weight_unit =
      current_user.weight_unit == "kg" ? "kg" : "lbs"

    @weight_multiplier =
      @weight_unit == "kg" ? 0.45359237 : 1.0

    all_sets = @workout_exercises.flat_map do |workout_exercise|
      workout_exercise.exercise_sets.to_a
    end

    completed_sets = all_sets.select(&:completed?)

    working_sets = completed_sets.select(&:working?)

    @planned_sets_count = all_sets.count
    @completed_sets_count = completed_sets.count

    @total_reps = working_sets.sum do |exercise_set|
      exercise_set.reps.to_i
    end

    @total_volume = @workout_exercises.sum do |workout_exercise|
      if assisted_exercise?(workout_exercise.exercise)
        0
      else
        workout_exercise.exercise_sets.sum(&:training_volume)
      end
    end

    @previous_sets = {}

    previous_working_movement_ids = ExerciseSet
      .working_sets
      .where(completed: true)
      .select(:workout_exercise_id)

    @workout_exercises.each do |workout_exercise|
      previous_workout_exercise = WorkoutExercise
        .joins(:workout)
        .where(exercise_id: workout_exercise.exercise_id)
        .where(id: previous_working_movement_ids)
        .where(workouts: { user_id: current_user.id })
        .where.not(workouts: { completed_at: nil })
        .where("workouts.started_at < ?", @workout.started_at)
        .order("workouts.started_at DESC, workout_exercises.position DESC")
        .first

      if previous_workout_exercise.present?
        previous_sets = previous_workout_exercise.exercise_sets
          .working_sets
          .where(completed: true)
          .order(:set_number)

        @previous_sets[workout_exercise.exercise_id] =
          previous_sets.each_with_index.to_h do |exercise_set, index|
            [index + 1, exercise_set]
          end
      end
    end

    @new_records = {}

    if @workout.completed_at.present?
      @workout_exercises.each do |workout_exercise|
        next if assisted_exercise?(workout_exercise.exercise)

        current_best = workout_exercise.exercise_sets
          .working_sets
          .where(completed: true)
          .where("weight > 0")
          .maximum(:weight)

        previous_best = ExerciseSet
          .working_sets
          .joins(workout_exercise: :workout)
          .where(completed: true)
          .where(
            workout_exercises: {
              exercise_id: workout_exercise.exercise_id
            }
          )
          .where(workouts: { user_id: current_user.id })
          .where.not(workouts: { completed_at: nil })
          .where("workouts.started_at < ?", @workout.started_at)
          .maximum(:weight)

        if current_best.present? &&
           (previous_best.nil? || current_best > previous_best)

          exercise_name = workout_exercise.exercise.name

          @new_records[exercise_name] = [
            @new_records[exercise_name].to_f,
            current_best
          ].max
        end
      end
    end

    render "workout_templates/show"
  end

  def finish
    workout = current_user.workouts.find(params[:id])

    result = workout.with_lock do
      if workout.completed_at.present?
        :already_completed

      elsif !ExerciseSet
        .joins(:workout_exercise)
        .where(workout_exercises: { workout_id: workout.id })
        .where(completed: true)
        .exists?

        :no_completed_sets

      else
        workout.update!(
          completed_at: Time.current,
          session_note: params.dig(:workout, :session_note)
        )

        :completed
      end
    end

    case result

    when :already_completed
      redirect_to workout_path(workout),
        alert: "This workout has already been completed.",
        status: :see_other

    when :no_completed_sets
      redirect_to workout_path(workout),
        alert: "Complete at least one set before finishing your workout.",
        status: :see_other

    when :completed
      redirect_to workout_path(workout),
        notice: "Workout complete! You earned 100 XP.",
        status: :see_other
    end

  rescue ActiveRecord::RecordInvalid => error
    redirect_to workout_path(workout),
      alert: error.record.errors.full_messages.to_sentence,
      status: :see_other
  end

  def cancel
    workout = current_user.workouts.find(params[:id])

    cancelled = workout.with_lock do
      if workout.completed_at.present?
        false
      else
        workout.destroy!
        true
      end
    end

    if cancelled
      redirect_to routines_path,
        notice: "Workout canceled. Your training history is unchanged.",
        status: :see_other
    else
      redirect_to workout_path(workout),
        alert: "A completed workout cannot be canceled.",
        status: :see_other
    end

  rescue ActiveRecord::RecordNotDestroyed
    redirect_to workout_path(workout),
      alert: "The workout could not be canceled.",
      status: :see_other
  end

  def destroy
    workout = current_user.workouts.find(params[:id])

    deleted = workout.with_lock do
      if workout.completed_at.nil?
        false
      else
        workout.destroy!
        true
      end
    end

    if deleted
      redirect_to workouts_path,
        notice: "Workout deleted. Your training statistics have been updated.",
        status: :see_other
    else
      redirect_to workouts_path,
        alert: "Use Cancel Workout for an active session.",
        status: :see_other
    end

  rescue ActiveRecord::RecordNotDestroyed
    redirect_to workouts_path,
      alert: "The workout could not be deleted.",
      status: :see_other
  end

  private

  def assisted_exercise?(exercise)
    exercise.name.to_s.downcase.include?("assisted")
  end
end
