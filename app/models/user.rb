class User < ApplicationRecord
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  has_many :routines,
           class_name: "Routine",
           foreign_key: "user_id",
           dependent: :destroy

  has_many :workouts,
           class_name: "Workout",
           foreign_key: "user_id",
           dependent: :destroy

  before_validation :synchronize_names

  validates :first_name, presence: true, on: :create
  validates :last_name, presence: true, on: :create

  private

  def synchronize_names
    if will_save_change_to_first_name? || will_save_change_to_last_name?
      self.first_name = first_name.to_s.strip
      self.last_name = last_name.to_s.strip

      self.name = [first_name, last_name]
        .reject(&:blank?)
        .join(" ")
    elsif will_save_change_to_name?
      self.first_name, self.last_name = name.to_s.strip.split(/\s+/, 2)
    end
  end
end
