class ProgressController < ApplicationController
  before_action :authenticate_user!

  RANGES = %w[1W 1M 3M 6M 1Y ALL].freeze

  def index
    @weight_unit =
      current_user.weight_unit == "kg" ? "kg" : "lbs"

    @weight_multiplier =
      @weight_unit == "kg" ? 0.45359237 : 1.0

    @ranges = RANGES

    @metrics = {
      "weight" => "Maximum Weight",
      "estimated_max" => "Estimated 1RM"
    }

    completed_sets = ExerciseSet
      .working_sets
      .joins(workout_exercise: [:workout, :exercise])
      .where(workouts: { user_id: current_user.id })
      .where.not(workouts: { completed_at: nil })
      .where(completed: true)
      .where("LOWER(exercises.name) NOT LIKE ?", "%assisted%")

    exercise_ids = completed_sets
      .distinct
      .pluck("workout_exercises.exercise_id")

    @exercises = Exercise
      .where(id: exercise_ids)
      .order(:name)

    @selected_exercise =
      @exercises.find_by(id: params[:exercise_id]) ||
      @exercises.first

    @all_exercise_points = []
    @recent_performance = []

    return unless @selected_exercise

    @goal = current_user.strength_goals
      .active
      .find_by(exercise_id: @selected_exercise.id)

    if @goal
      @metrics["goal_weight"] =
        "Weight at #{@goal.target_reps}+ Reps"
    end

    @metric =
      @metrics.key?(params[:metric]) ?
        params[:metric] : "weight"

    @metric_label = @metrics.fetch(@metric)

    rows = completed_sets
      .where(
        workout_exercises: {
          exercise_id: @selected_exercise.id
        }
      )
      .pluck(
        "workouts.id",
        "workouts.started_at",
        Arel.sql("workouts.source_data ->> 'original_date'"),
        "exercise_sets.weight",
        "exercise_sets.reps"
      )

    @all_exercise_points = rows
      .group_by { |row| row[0] }
      .map do |workout_id, sets|

        date = historical_date(
          sets.first[1],
          sets.first[2]
        )

        heaviest_set = sets.max_by do |row|
          [row[3].to_f, row[4].to_i]
        end

        estimated_max = sets.filter_map do |row|
          weight = row[3].to_f
          reps = row[4].to_i

          next unless weight.positive?
          next unless reps.between?(1, 10)

          if reps == 1
            weight
          else
            weight * (1 + reps / 30.0)
          end
        end.max

        comparable_weight =
          if @goal
            sets.filter_map do |row|
              if row[4].to_i >= @goal.target_reps
                row[3]
              end
            end.max
          end

        {
          workout_id: workout_id,
          date: date,

          weight: display_weight(heaviest_set[3]),
          reps: heaviest_set[4].to_i,

          estimated_max: estimated_max &&
            display_weight(estimated_max),

          goal_weight: comparable_weight &&
            display_weight(comparable_weight),

          goal_weight_raw: comparable_weight
        }
      end
      .sort_by do |point|
        [point[:date], point[:workout_id]]
      end

    @today = Date.current

    @range =
      if RANGES.include?(params[:range])
        params[:range]

      elsif @all_exercise_points.first &&
            @all_exercise_points.first[:date] < @today - 3.months &&
            @all_exercise_points.last[:date] >= @today - 3.months

        "3M"
      else
        "ALL"
      end

    cutoff = range_start(@range)

    @exercise_points = @all_exercise_points.select do |point|
      cutoff.nil? || point[:date] >= cutoff
    end

    @personal_best = @all_exercise_points
      .map { |point| point[:weight] }
      .max

    @latest_session = @all_exercise_points.last

    metric_points = @exercise_points.filter_map do |point|
      value = point[@metric.to_sym]

      next if value.nil?

      {
        date: point[:date],
        value: value,
        workout_id: point[:workout_id]
      }
    end

    @latest_value = metric_points.last&.fetch(:value)

    @period_change =
      if metric_points.size >= 2
        (
          metric_points.last[:value] -
          metric_points.first[:value]
        ).round(1)
      end

    @period_sessions = @exercise_points.size

    if @goal
      build_goal_progress
    end

    chart_target =
      if @goal && @metric == "goal_weight"
        @goal_target_weight
      end

    @strength_chart = build_chart(
      metric_points,
      from_date: cutoff || metric_points.first&.fetch(:date),
      to_date: @today,
      target: chart_target
    )

    @recent_performance = @exercise_points
      .last(10)
      .reverse
  end

  private

  def display_weight(weight)
    (
      weight.to_f * @weight_multiplier
    ).round(1)
  end

  def build_goal_progress
    comparable_sessions = @all_exercise_points.select do |point|
      point[:goal_weight_raw].present?
    end

    @goal_target_weight = display_weight(
      @goal.target_weight
    )

    @latest_comparable = comparable_sessions.last

    @best_comparable = comparable_sessions.max_by do |point|
      point[:goal_weight_raw]
    end

    best_weight =
      @best_comparable&.fetch(:goal_weight_raw).to_d

    @goal_met = best_weight >= @goal.target_weight

    @goal_percentage = [
      (
        best_weight / @goal.target_weight * 100
      ).round(1).to_f,
      100
    ].min

    @goal_gap = display_weight(
      [
        @goal.target_weight - best_weight,
        0
      ].max
    )
  end

  def historical_date(started_at, original_date)
    if original_date.present?
      Date.iso8601(original_date.first(10))
    else
      started_at.in_time_zone.to_date
    end
  rescue ArgumentError
    started_at.in_time_zone.to_date
  end

  def range_start(range)
    case range
    when "1W"
      @today - 6.days
    when "1M"
      @today - 1.month
    when "3M"
      @today - 3.months
    when "6M"
      @today - 6.months
    when "1Y"
      @today - 1.year
    else
      nil
    end
  end

  def build_chart(
    points,
    from_date:,
    to_date:,
    target: nil
  )
    return nil if points.empty?

    width = 900
    height = 320

    left = 80
    right = 25
    top = 25
    bottom = 50

    plot_width = width - left - right
    plot_height = height - top - bottom

    values = points.map { |point| point[:value].to_f }

    values << target.to_f if target.present?

    minimum = values.min
    maximum = values.max

    padding = [
      (maximum - minimum) * 0.15,
      maximum.abs * 0.03,
      1
    ].max

    lower = [minimum - padding, 0].max
    upper = maximum + padding

    rough_step = (upper - lower) / 5.0

    magnitude = 10.0**Math.log10(rough_step).floor

    step = [1, 2, 2.5, 5, 10]
      .map { |value| value * magnitude }
      .find { |value| value >= rough_step }

    y_min = (lower / step).floor * step
    y_max = (upper / step).ceil * step

    y_max = y_min + step if y_max == y_min

    from_date ||= points.first[:date]

    to_date = [to_date, points.last[:date]].max

    day_span = [(to_date - from_date).to_f, 1].max

    y_position = lambda do |value|
      top + plot_height -
        ((value - y_min) / (y_max - y_min)) * plot_height
    end

    plotted_points = points.map do |point|
      point.merge(
        x: left +
          ((point[:date] - from_date).to_f / day_span) *
          plot_width,

        y: y_position.call(point[:value])
      )
    end

    y_ticks = []
    tick = y_min

    while tick <= y_max + step * 0.001
      y_ticks << {
        label: tick.round(2),
        y: y_position.call(tick)
      }

      tick += step
    end

    x_ticks = 6.times.map do |index|
      fraction = index / 5.0

      date = from_date + (day_span * fraction).round

      {
        x: left + fraction * plot_width,

        label: date.strftime(
          day_span > 365 ? "%b %Y" : "%b %d"
        )
      }
    end

    {
      width: width,
      height: height,
      left: left,
      right: width - right,
      baseline: top + plot_height,
      plot_width: plot_width,
      points: plotted_points,
      y_ticks: y_ticks,
      x_ticks: x_ticks,

      target_y: target.present? ?
        y_position.call(target) : nil,

      target_value: target,

      line_points: plotted_points.map do |point|
        "#{point[:x].round(2)},#{point[:y].round(2)}"
      end.join(" ")
    }
  end
end
