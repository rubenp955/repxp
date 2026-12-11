# == Schema Information
#
# Table name: workout_imports
#
#  id                 :bigint           not null, primary key
#  completed_at       :datetime
#  error_message      :text
#  exercise_mapping   :jsonb            not null
#  file_checksum      :string
#  filename           :string
#  import_summary     :jsonb            not null
#  imported_workouts  :integer          default(0), not null
#  raw_csv            :text
#  skipped_workouts   :integer          default(0), not null
#  source             :string           default("strong"), not null
#  source_timezone    :string
#  source_weight_unit :string
#  status             :string           default("pending"), not null
#  total_workouts     :integer          default(0), not null
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  user_id            :bigint           not null
#
# Indexes
#
#  index_workout_imports_on_user_id                    (user_id)
#  index_workout_imports_on_user_id_and_file_checksum  (user_id,file_checksum)
#
# Foreign Keys
#
#  fk_rails_...  (user_id => users.id)
#
class WorkoutImport < ApplicationRecord
  belongs_to :user

  has_many :workouts, dependent: :nullify

  validates :source, presence: true

  validates :status, inclusion: {
    in: %w[pending reviewing importing completed failed]
  }

  validates :source_weight_unit, inclusion: {
    in: %w[lbs kg]
  }, allow_nil: true

  def completed?
    status == "completed"
  end

  def failed?
    status == "failed"
  end

  def importing?
    status == "importing"
  end
end
