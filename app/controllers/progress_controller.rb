class ProgressController < ApplicationController
  before_action :authenticate_user!

  def index
    @weight_unit = current_user.weight_unit == "kg" ? "kg" : "lbs"
    @weight_multiplier = @weight_unit == "kg" ? 0.45359237 : 1.0

    completed_sets = ExerciseSet
      .joins(workout_exercise: :workout)
      .where(workouts: { user_id: current_user.id })
      .where.not(workouts: { completed_at: nil })
      .where(completed: true)

    exercise_ids = completed_sets
      .distinct
      .pluck("workout_exercises.exercise_id")

    @exercises = Exercise.where(id: exercise_ids).order(:name)

    @selected_exercise =
      @exercises.find_by(id: params[:exercise_id]) || @exercises.first

    @exercise_points = []

    if @selected_exercise
      rows = completed_sets
        .where(workout_exercises: { exercise_id: @selected_exercise.id })
        .pluck(
          "workouts.id",
          "workouts.completed_at",
          "exercise_sets.weight",
          "exercise_sets.reps"
        )

      @exercise_points = rows.group_by { |row| row[0] }
        .map do |workout_id, sets|
          date = sets.first[1]

          max_weight = sets.map { |row| row[2].to_f }.max

          {
            workout_id: workout_id,
            date: date,
            label: date.strftime("%b %d"),
            value: (max_weight * @weight_multiplier).round(1),
            volume: (
              sets.sum { |row| row[2].to_f * row[3].to_i } *
              @weight_multiplier
            ).round(1)
          }
        end.sort_by { |point| [point[:date], point[:workout_id]] }

      @personal_best = @exercise_points.map { |point| point[:value] }.max

      @weight_change = (
        @exercise_points.last[:value] -
        @exercise_points.first[:value]
      ).round(1)
    end

    first_week = Date.current.beginning_of_week - 7.weeks

    weekly_rows = completed_sets
      .where("workouts.completed_at >= ?", first_week.in_time_zone)
      .pluck(
        "workouts.completed_at",
        "exercise_sets.weight",
        "exercise_sets.reps"
      )

    grouped_weeks = weekly_rows.group_by do |row|
      row[0].in_time_zone.to_date.beginning_of_week
    end

    @weekly_points = 8.times.map do |index|
      week = first_week + index.weeks

      sets = grouped_weeks.fetch(week, [])

      volume = sets.sum { |row| row[1].to_f * row[2].to_i }

      {
        label: week.strftime("%b %d"),
        value: (volume * @weight_multiplier).round
      }
    end
  end
end
