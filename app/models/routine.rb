class Routine < ApplicationRecord
  include Auditable

  has_many :routine_exercises, dependent: :destroy
  has_many :workouts, dependent: :destroy
  has_many :exercises, through: :routine_exercises

  validates :name, presence: true, uniqueness: true

  DAYS = %w[monday tuesday wednesday thursday friday saturday sunday].freeze

  # Scheduled exercises for one day, in the order they're done.
  def scheduled_on(day)
    routine_exercises.includes(:exercise).select { |re| re.day_of_week == day }.sort_by { |re| [re.order, re.id] }
  end

  # The days of the week that have at least one exercise, in week order.
  def active_days
    days = routine_exercises.map(&:day_of_week).uniq
    DAYS.select { |d| days.include?(d) }
  end
end
