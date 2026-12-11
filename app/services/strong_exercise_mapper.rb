class StrongExerciseMapper
  ALIASES = {
    "Ab Wheel" => "Ab Wheel Rollout",
    "Arnold Press (Dumbbell)" => "Arnold Press",
    "Bench Press - Close Grip (Barbell)" => "Close-Grip Bench Press",
    "Bench Press (Barbell)" => "Barbell Bench Press",
    "Bench Press (Dumbbell)" => "Dumbbell Bench Press",
    "Bent Over One Arm Row (Dumbbell)" => "One-Arm Dumbbell Row",
    "Bent Over Row (Barbell)" => "Barbell Row",
    "Bicep Curl (Barbell)" => "Barbell Curl",
    "Bicep Curl (Cable)" => "Cable Curl",
    "Bicep Curl (Dumbbell)" => "Dumbbell Curl",
    "Chest Fly (Dumbbell)" => "Dumbbell Fly",
    "Crunch (Machine)" => "Machine Abdominal Crunch",
    "Deadlift (Barbell)" => "Conventional Deadlift",
    "Decline Bench Press (Dumbbell)" => "Decline Dumbbell Press",
    "Front Raise (Dumbbell)" => "Front Raise",
    "Hammer Curl (Dumbbell)" => "Hammer Curl",
    "Hip Abductor (Machine)" => "Machine Hip Abduction",
    "Incline Bench Press (Barbell)" => "Incline Barbell Bench Press",
    "Incline Bench Press (Dumbbell)" => "Incline Dumbbell Press",
    "Lat Pulldown (Cable)" => "Lat Pulldown",
    "Lateral Raise (Cable)" => "Cable Lateral Raise",
    "Lateral Raise (Dumbbell)" => "Lateral Raise",
    "Leg Extension (Machine)" => "Leg Extension",
    "Lunge (Dumbbell)" => "Dumbbell Lunge",
    "Lying Leg Curl (Machine)" => "Lying Leg Curl",
    "Overhead Press (Dumbbell)" => "Dumbbell Shoulder Press",
    "Pull Up" => "Pull-Up",
    "Push Up" => "Push-Up",
    "Seated Calf Raise (Machine)" => "Seated Calf Raise",
    "Seated Leg Curl (Machine)" => "Seated Leg Curl",
    "Seated Overhead Press (Barbell)" => "Seated Barbell Shoulder Press",
    "Seated Row (Cable)" => "Seated Cable Row",
    "Shoulder Press (Machine)" => "Machine Shoulder Press",
    "Shrug (Dumbbell)" => "Dumbbell Shrug",
    "Squat (Barbell)" => "Barbell Squat",
    "Standing Calf Raise (Machine)" => "Standing Calf Raise",
    "Triceps Pushdown (Cable - Straight Bar)" => "Triceps Pushdown",
    "Upright Row (Barbell)" => "Upright Row"
  }.freeze

  NEW_EXERCISES = {
    "Back Extension (Machine)" => ["Back", "Machine"],
    "Bench Dip" => ["Triceps", "Bodyweight"],
    "Bench Press (Smith Machine)" => ["Chest", "Smith Machine"],
    "Bench Press (Strength)" => ["Chest", "Unspecified"],
    "Cable Kickback" => ["Unclassified", "Cable"],
    "Cable Twist" => ["Core", "Cable"],
    "Calf Press on Seated Leg Press" => ["Calves", "Machine"],
    "Chest Fly" => ["Chest", "Unspecified"],
    "Chest Fly (Band)" => ["Chest", "Resistance Band"],
    "Cycling (Indoor)" => ["Cardio", "Bike"],
    "Deadlift (Band)" => ["Full Body", "Resistance Band"],
    "Deadlift (Dumbbell)" => ["Full Body", "Dumbbell"],
    "Decline Crunch" => ["Core", "Bodyweight"],
    "Flat Leg Raise" => ["Core", "Bodyweight"],
    "Glute Ham Raise" => ["Hamstrings", "GHD"],
    "Glute Kickback (Machine)" => ["Glutes", "Machine"],
    "Goblet Squat (Kettlebell)" => ["Quads", "Kettlebell"],
    "Incline Bench Rear Delt Row" => ["Shoulders", "Unspecified"],
    "Incline Chest Press (Machine)" => ["Chest", "Machine"],
    "Ironmans" => ["Unclassified", "Unspecified"],
    "Iso-Lateral Row (Machine)" => ["Back", "Machine"],
    "Knee Raise (Captain's Chair)" => ["Core", "Captain's Chair"],
    "Lat Pulldown - Underhand (Band)" => ["Back", "Resistance Band"],
    "Lateral Raise (Band)" => ["Shoulders", "Resistance Band"],
    "Leg Swings" => ["Mobility", "Bodyweight"],
    "Pike Pushups" => ["Shoulders", "Bodyweight"],
    "Plank" => ["Core", "Bodyweight"],
    "Pull-ups (Strength)" => ["Back", "Unspecified"],
    "Rear Delts" => ["Shoulders", "Unspecified"],
    "Rotator Cuffs" => ["Shoulders", "Unspecified"],
    "Scapular Pull-Ups" => ["Back", "Bodyweight"],
    "Seated Leg Press (Machine)" => ["Quads", "Machine"],
    "Seated Overhead Press (Dumbbell)" => ["Shoulders", "Dumbbell"],
    "Seated Row (Machine)" => ["Back", "Machine"],
    "Single Plate Press" => ["Chest", "Weight Plate"],
    "Skullcrusher (Barbell)" => ["Triceps", "Barbell"],
    "Skullcrusher (Dumbbell)" => ["Triceps", "Dumbbell"],
    "Squat (Dumbbell)" => ["Quads", "Dumbbell"],
    "Squat (Machine)" => ["Quads", "Machine"],
    "Standing Calf Raise (Bodyweight)" => ["Calves", "Bodyweight"],
    "Standing Calf Raise (Dumbbell)" => ["Calves", "Dumbbell"],
    "Straight Pulldown" => ["Back", "Unspecified"],
    "Stretching" => ["Mobility", "Bodyweight"],
    "Stretching - Chest" => ["Mobility", "Bodyweight"],
    "Tricep Pushups" => ["Triceps", "Bodyweight"],
    "Triceps Dip (Assisted)" => ["Triceps", "Unspecified"],
    "Triceps Extension" => ["Triceps", "Unspecified"],
    "Triceps Extension (Cable)" => ["Triceps", "Cable"],
    "Triceps Extension (Dumbbell)" => ["Triceps", "Dumbbell"],
    "Triceps Extension (Machine)" => ["Triceps", "Machine"],
    "Upright Row (Cable)" => ["Shoulders", "Cable"],
    "Upright Row (Dumbbell)" => ["Shoulders", "Dumbbell"],
    "Walking" => ["Cardio", "Bodyweight"]
  }.freeze

  def self.call(exercise_names)
    new(exercise_names).preview
  end

  def initialize(exercise_names)
    @exercise_names = exercise_names.uniq.sort

    @catalog = Exercise.all.index_by do |exercise|
      normalize(exercise.name)
    end
  end

  def preview
    mappings = @exercise_names.map do |source_name|
      map_exercise(source_name)
    end

    {
      summary: {
        total: mappings.size,
        matched: mappings.count { |m| m[:status] == "matched" },
        proposed_new: mappings.count { |m| m[:status] == "proposed_new" },
        unresolved: mappings.count { |m| m[:status] == "unresolved" }
      },
      mappings: mappings
    }
  end

  private

  def map_exercise(source_name)
    target_name = ALIASES.fetch(source_name, source_name)

    existing_exercise = @catalog[normalize(target_name)]

    if existing_exercise
      return {
        source_name: source_name,
        status: "matched",
        exercise_id: existing_exercise.id,
        target_name: existing_exercise.name,
        muscle_group: existing_exercise.muscle_group,
        equipment: existing_exercise.equipment
      }
    end

    if NEW_EXERCISES.key?(source_name)
      muscle_group, equipment = NEW_EXERCISES[source_name]

      return {
        source_name: source_name,
        status: "proposed_new",
        exercise_id: nil,
        target_name: source_name,
        muscle_group: muscle_group,
        equipment: equipment
      }
    end

    {
      source_name: source_name,
      status: "unresolved",
      exercise_id: nil,
      target_name: nil,
      muscle_group: nil,
      equipment: nil
    }
  end

  def normalize(name)
    name.to_s.downcase.strip.gsub(/\s+/, " ")
  end
end
