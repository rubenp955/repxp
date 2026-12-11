class PresetRoutineLibrary
  PROGRAMS = [
    {
      key: "push-pull-legs",
      name: "Push / Pull / Legs",
      goal: "Muscle Growth",
      frequency: "3–6 days per week",
      description: "Separate pushing, pulling and lower-body movements into focused training sessions.",

      sessions: [
        {
          name: "Push",
          exercises: [
            ["Barbell Bench Press", 3, 6, 10],
            ["Incline Dumbbell Press", 3, 8, 12],
            ["Dumbbell Shoulder Press", 3, 8, 12],
            ["Cable Fly", 2, 12, 15],
            ["Lateral Raise", 3, 12, 15],
            ["Triceps Pushdown", 3, 10, 15]
          ]
        },
        {
          name: "Pull",
          exercises: [
            ["Lat Pulldown", 3, 8, 12],
            ["Barbell Row", 3, 6, 10],
            ["Seated Cable Row", 3, 8, 12],
            ["Reverse Fly", 3, 12, 15],
            ["Dumbbell Curl", 3, 10, 12],
            ["Hammer Curl", 2, 10, 15]
          ]
        },
        {
          name: "Legs",
          exercises: [
            ["Barbell Squat", 3, 6, 10],
            ["Romanian Deadlift", 3, 8, 12],
            ["Leg Press", 3, 10, 12],
            ["Leg Curl", 3, 10, 15],
            ["Leg Extension", 2, 12, 15],
            ["Standing Calf Raise", 3, 12, 15]
          ]
        }
      ]
    },

    {
      key: "upper-lower",
      name: "Upper / Lower",
      goal: "Balanced Development",
      frequency: "4 days per week",
      description: "Alternate upper- and lower-body sessions with different movement emphases throughout the week.",

      sessions: [
        {
          name: "Upper A",
          exercises: [
            ["Barbell Bench Press", 3, 6, 10],
            ["Barbell Row", 3, 6, 10],
            ["Overhead Press", 3, 8, 10],
            ["Lat Pulldown", 3, 8, 12],
            ["Dumbbell Curl", 2, 10, 15],
            ["Triceps Pushdown", 2, 10, 15]
          ]
        },
        {
          name: "Lower A",
          exercises: [
            ["Barbell Squat", 3, 6, 10],
            ["Romanian Deadlift", 3, 8, 10],
            ["Leg Extension", 3, 10, 15],
            ["Leg Curl", 2, 10, 15],
            ["Standing Calf Raise", 3, 12, 15]
          ]
        },
        {
          name: "Upper B",
          exercises: [
            ["Incline Dumbbell Press", 3, 8, 12],
            ["Seated Cable Row", 3, 8, 12],
            ["Lat Pulldown", 3, 8, 12],
            ["Lateral Raise", 3, 12, 15],
            ["Reverse Fly", 2, 12, 15],
            ["Hammer Curl", 2, 10, 15],
            ["Overhead Triceps Extension", 2, 10, 15]
          ]
        },
        {
          name: "Lower B",
          exercises: [
            ["Leg Press", 3, 8, 12],
            ["Hip Thrust", 3, 8, 12],
            ["Leg Curl", 3, 10, 15],
            ["Leg Extension", 2, 12, 15],
            ["Standing Calf Raise", 3, 12, 15]
          ]
        }
      ]
    },

    {
      key: "full-body",
      name: "Full Body",
      goal: "Training Efficiency",
      frequency: "3 days per week",
      description: "Train major muscle groups in each session using a straightforward and flexible structure.",

      sessions: [
        {
          name: "Full Body A",
          exercises: [
            ["Barbell Squat", 3, 8, 10],
            ["Barbell Bench Press", 3, 8, 10],
            ["Seated Cable Row", 3, 8, 12],
            ["Leg Curl", 2, 10, 15],
            ["Dumbbell Curl", 2, 10, 12]
          ]
        },
        {
          name: "Full Body B",
          exercises: [
            ["Romanian Deadlift", 3, 8, 10],
            ["Dumbbell Shoulder Press", 3, 8, 12],
            ["Lat Pulldown", 3, 8, 12],
            ["Leg Press", 2, 10, 12],
            ["Triceps Pushdown", 2, 10, 15]
          ]
        },
        {
          name: "Full Body C",
          exercises: [
            ["Leg Press", 3, 8, 12],
            ["Incline Dumbbell Press", 3, 8, 12],
            ["One-Arm Dumbbell Row", 3, 8, 12],
            ["Hip Thrust", 2, 10, 12],
            ["Lateral Raise", 2, 12, 15]
          ]
        }
      ]
    },

    {
      key: "strength-foundation",
      name: "Strength Foundation",
      goal: "Strength Development",
      frequency: "3 days per week",
      description: "Prioritize compound movements and measurable improvements in lifting performance.",

      sessions: [
        {
          name: "Squat Focus",
          exercises: [
            ["Barbell Squat", 3, 4, 6],
            ["Barbell Bench Press", 3, 6, 8],
            ["Barbell Row", 3, 6, 8],
            ["Leg Curl", 2, 10, 12]
          ]
        },
        {
          name: "Press Focus",
          exercises: [
            ["Barbell Bench Press", 3, 4, 6],
            ["Overhead Press", 3, 6, 8],
            ["Lat Pulldown", 3, 8, 10],
            ["Leg Press", 3, 8, 10]
          ]
        },
        {
          name: "Posterior Chain Focus",
          exercises: [
            ["Romanian Deadlift", 3, 5, 8],
            ["Barbell Row", 3, 5, 8],
            ["Incline Dumbbell Press", 3, 6, 10],
            ["Barbell Squat", 3, 6, 8]
          ]
        }
      ]
    }
  ].freeze

  def self.all
    PROGRAMS
  end

  def self.find(key)
    PROGRAMS.find do |program|
      program[:key] == key
    end
  end

  def self.exercise_names
    PROGRAMS.flat_map do |program|
      program[:sessions].flat_map do |session|
        session[:exercises].map(&:first)
      end
    end.uniq
  end
end
