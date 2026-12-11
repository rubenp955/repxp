namespace :exercise_library do

  desc "Create the original RepXP exercise catalog"

  task base: :environment do

    exercises = [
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
      ["Reverse Fly", "Shoulders", "Dumbbell"],

      ["Dumbbell Curl", "Biceps", "Dumbbell"],
      ["Hammer Curl", "Biceps", "Dumbbell"],

      ["Triceps Pushdown", "Triceps", "Cable"],
      ["Overhead Triceps Extension", "Triceps", "Dumbbell"],

      ["Barbell Squat", "Quads", "Barbell"],
      ["Leg Press", "Quads", "Machine"],
      ["Leg Extension", "Quads", "Machine"],

      ["Romanian Deadlift", "Hamstrings", "Barbell"],
      ["Leg Curl", "Hamstrings", "Machine"],

      ["Standing Calf Raise", "Calves", "Machine"],

      ["Hip Thrust", "Glutes", "Barbell"]
    ]

    Exercise.transaction do

      exercises.each do |name, muscle_group, equipment|

        next if Exercise.where("LOWER(name) = ?", name.downcase).exists?

        Exercise.create!(
          name: name,
          muscle_group: muscle_group,
          equipment: equipment
        )

        puts "Added: #{name}"

      end

    end

    puts "Base exercise catalog ready."

  end

  desc "Initialize the complete RepXP exercise library"

  task setup: [
    "exercise_library:base",
    "exercise_library:expand"
  ] do

    puts "Complete exercise library ready."
    puts "Total exercises: #{Exercise.count}"

  end

end
