namespace :exercise_library do
  desc "Expand the RepXP exercise catalog without modifying existing exercises"

  task expand: :environment do

    catalog = {

      "Chest" => [
        ["Dumbbell Bench Press", "Dumbbell"],
        ["Incline Barbell Bench Press", "Barbell"],
        ["Decline Barbell Bench Press", "Barbell"],
        ["Decline Dumbbell Press", "Dumbbell"],
        ["Dumbbell Fly", "Dumbbell"],
        ["Pec Deck Fly", "Machine"],
        ["Push-Up", "Bodyweight"],
        ["Chest Dip", "Bodyweight"],
        ["Incline Cable Fly", "Cable"]
      ],

      "Back" => [
        ["Chin-Up", "Bodyweight"],
        ["Neutral-Grip Pull-Up", "Bodyweight"],
        ["Assisted Pull-Up", "Machine"],
        ["Close-Grip Lat Pulldown", "Cable"],
        ["Wide-Grip Lat Pulldown", "Cable"],
        ["Chest-Supported Dumbbell Row", "Dumbbell"],
        ["T-Bar Row", "Barbell"],
        ["Machine Row", "Machine"],
        ["Straight-Arm Pulldown", "Cable"],
        ["Single-Arm Cable Row", "Cable"]
      ],

      "Shoulders" => [
        ["Seated Barbell Shoulder Press", "Barbell"],
        ["Arnold Press", "Dumbbell"],
        ["Machine Shoulder Press", "Machine"],
        ["Cable Lateral Raise", "Cable"],
        ["Front Raise", "Dumbbell"],
        ["Face Pull", "Cable"],
        ["Rear Delt Cable Fly", "Cable"],
        ["Upright Row", "Barbell"]
      ],

      "Biceps" => [
        ["Barbell Curl", "Barbell"],
        ["EZ-Bar Curl", "EZ Bar"],
        ["Preacher Curl", "EZ Bar"],
        ["Incline Dumbbell Curl", "Dumbbell"],
        ["Cable Curl", "Cable"],
        ["Concentration Curl", "Dumbbell"],
        ["Reverse Curl", "Barbell"]
      ],

      "Triceps" => [
        ["Close-Grip Bench Press", "Barbell"],
        ["Skull Crusher", "EZ Bar"],
        ["Triceps Dip", "Bodyweight"],
        ["Rope Triceps Pushdown", "Cable"],
        ["Single-Arm Triceps Pushdown", "Cable"],
        ["Cable Overhead Triceps Extension", "Cable"],
        ["Dumbbell Triceps Kickback", "Dumbbell"]
      ],

      "Quads" => [
        ["Front Squat", "Barbell"],
        ["Goblet Squat", "Dumbbell"],
        ["Hack Squat", "Machine"],
        ["Bulgarian Split Squat", "Dumbbell"],
        ["Dumbbell Lunge", "Dumbbell"],
        ["Reverse Lunge", "Dumbbell"],
        ["Smith Machine Squat", "Smith Machine"],
        ["Step-Up", "Dumbbell"]
      ],

      "Hamstrings" => [
        ["Stiff-Leg Deadlift", "Barbell"],
        ["Dumbbell Romanian Deadlift", "Dumbbell"],
        ["Seated Leg Curl", "Machine"],
        ["Lying Leg Curl", "Machine"],
        ["Nordic Hamstring Curl", "Bodyweight"],
        ["Single-Leg Romanian Deadlift", "Dumbbell"]
      ],

      "Glutes" => [
        ["Glute Bridge", "Bodyweight"],
        ["Cable Glute Kickback", "Cable"],
        ["Cable Hip Abduction", "Cable"],
        ["Machine Hip Abduction", "Machine"],
        ["Cable Pull Through", "Cable"]
      ],

      "Calves" => [
        ["Seated Calf Raise", "Machine"],
        ["Leg Press Calf Raise", "Machine"],
        ["Single-Leg Calf Raise", "Bodyweight"],
        ["Smith Machine Calf Raise", "Smith Machine"]
      ],

      "Core" => [
        ["Crunch", "Bodyweight"],
        ["Reverse Crunch", "Bodyweight"],
        ["Cable Crunch", "Cable"],
        ["Hanging Knee Raise", "Bodyweight"],
        ["Hanging Leg Raise", "Bodyweight"],
        ["Ab Wheel Rollout", "Ab Wheel"],
        ["Bicycle Crunch", "Bodyweight"],
        ["Russian Twist", "Bodyweight"],
        ["Dead Bug", "Bodyweight"],
        ["Pallof Press", "Cable"],
        ["Decline Sit-Up", "Bodyweight"],
        ["Machine Abdominal Crunch", "Machine"]
      ],

      "Traps" => [
        ["Barbell Shrug", "Barbell"],
        ["Dumbbell Shrug", "Dumbbell"],
        ["Cable Shrug", "Cable"]
      ],

      "Forearms" => [
        ["Wrist Curl", "Dumbbell"],
        ["Reverse Wrist Curl", "Dumbbell"]
      ],

      "Adductors" => [
        ["Machine Hip Adduction", "Machine"],
        ["Cable Hip Adduction", "Cable"]
      ],

      "Full Body" => [
        ["Conventional Deadlift", "Barbell"],
        ["Sumo Deadlift", "Barbell"],
        ["Trap Bar Deadlift", "Trap Bar"],
        ["Kettlebell Swing", "Kettlebell"]
      ]

    }

    existing_names = Exercise.pluck(:name).map do |name|
      name.to_s.strip.downcase
    end

    created_count = 0
    skipped_count = 0

    Exercise.transaction do

      catalog.each do |muscle_group, exercises|

        exercises.each do |name, equipment|

          normalized_name = name.strip.downcase

          if existing_names.include?(normalized_name)

            skipped_count += 1
            next

          end

          Exercise.create!(
            name: name,
            muscle_group: muscle_group,
            equipment: equipment
          )

          existing_names << normalized_name

          created_count += 1

          puts "Added: #{name}"

        end

      end

    end

    puts ""
    puts "========================================"
    puts "RepXP Exercise Library"
    puts "========================================"
    puts "New exercises added: #{created_count}"
    puts "Existing exercises skipped: #{skipped_count}"
    puts "Total exercises: #{Exercise.count}"
    puts ""

    puts "Exercises by muscle group:"

    Exercise.group(:muscle_group).count.sort_by do |group, count|
      group.to_s
    end.each do |group, count|

      puts "#{group}: #{count}"

    end

    puts ""
    puts "Exercise library expansion complete!"

  end
end
