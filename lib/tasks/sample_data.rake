desc "Populate RepXP with sample data"
task sample_data: :environment do

  # Exercise catalog
  catalog = [
    ["Barbell Bench Press", "Chest", "Barbell"],
    ["Incline Dumbbell Press", "Chest", "Dumbbell"],
    ["Cable Fly", "Chest", "Cable"],
    ["Machine Chest Press", "Chest", "Machine"],

    ["Pull-Up", "Back", "Bodyweight"],
    ["Lat Pulldown", "Back", "Cable"],
    ["Barbell Row", "Back", "Barbell"],
    ["One-Arm Dumbbell Row", "Back", "Dumbbell"],
    ["Seated Cable Row", "Back", "Cable"],

    ["Overhead Press", "Shoulders", "Barbell"],
    ["Dumbbell Shoulder Press", "Shoulders", "Dumbbell"],
    ["Lateral Raise", "Shoulders", "Dumbbell"],
    ["Reverse Fly", "Shoulders", "Machine"],

    ["Dumbbell Curl", "Biceps", "Dumbbell"],
    ["Hammer Curl", "Biceps", "Dumbbell"],
    ["Triceps Pushdown", "Triceps", "Cable"],
    ["Overhead Triceps Extension", "Triceps", "Cable"],

    ["Barbell Squat", "Quads", "Barbell"],
    ["Leg Press", "Quads", "Machine"],
    ["Leg Extension", "Quads", "Machine"],
    ["Romanian Deadlift", "Hamstrings", "Barbell"],
    ["Leg Curl", "Hamstrings", "Machine"],
    ["Standing Calf Raise", "Calves", "Machine"],
    ["Hip Thrust", "Glutes", "Barbell"]
  ]

  catalog.each do |name, muscle_group, equipment|
    Exercise.find_or_create_by!(name: name) do |exercise|
      exercise.muscle_group = muscle_group
      exercise.equipment = equipment
    end
  end

  puts "#{Exercise.count} exercises available."

  # Use the test account we already created
  user = User.find_by(email: "test@example.com")

  unless user
    puts "Test account not found. Exercise catalog created."
    next
  end

  # Demonstration routines and starting weights in lbs
  routine_data = {
    "Demo Push Day" => [
      ["Barbell Bench Press", 185],
      ["Incline Dumbbell Press", 55],
      ["Triceps Pushdown", 40]
    ],
    "Demo Pull Day" => [
      ["Lat Pulldown", 120],
      ["One-Arm Dumbbell Row", 65],
      ["Dumbbell Curl", 30]
    ],
    "Demo Leg Day" => [
      ["Barbell Squat", 185],
      ["Romanian Deadlift", 155],
      ["Leg Press", 270]
    ]
  }

  # Create routines
  routine_data.each do |routine_name, exercises|

    routine = user.routines.find_or_create_by!(
      name: routine_name
    )

    exercises.each_with_index do |(exercise_name, weight), index|

      exercise = Exercise.find_by!(name: exercise_name)

      routine.routine_exercises.find_or_create_by!(
        position: index + 1
      ) do |record|
        record.exercise = exercise
        record.target_sets = 3
        record.target_rep_min = 8
        record.target_rep_max = 12
      end

    end
  end

  # Create six weeks of fictional workout history
  6.times do |week|

    routine_data.each_with_index do |(routine_name, exercises), day|

      routine = user.routines.find_by!(name: routine_name)
      note = "RepXP demo: Week #{week + 1} - #{routine_name}"

      next if user.workouts.exists?(session_note: note)

      start_time = Time.current.beginning_of_week -
                   (6 - week).weeks + (day * 2).days + 17.hours

      Workout.transaction do

        workout = user.workouts.create!(
          routine: routine,
          started_at: start_time,
          completed_at: start_time + 60.minutes,
          session_note: note
        )

        exercises.each_with_index do |(exercise_name, base_weight), index|

          exercise = Exercise.find_by!(name: exercise_name)

          workout_exercise = workout.workout_exercises.create!(
            exercise: exercise,
            position: index + 1
          )

          3.times do |set_index|

            workout_exercise.exercise_sets.create!(
              set_number: set_index + 1,
              weight: base_weight + (week * 2.5),
              reps: 10 - set_index + (week % 2),
              completed: true
            )

          end
        end
      end
    end
  end

  puts "Sample data successfully created!"
  puts "Exercises: #{Exercise.count}"
  puts "Routines: #{user.routines.count}"
  puts "Workouts: #{user.workouts.count}"
  puts "Workout exercises: #{WorkoutExercise.count}"
  puts "Exercise sets: #{ExerciseSet.count}"

end
