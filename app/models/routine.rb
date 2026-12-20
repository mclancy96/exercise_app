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

  # Adds one exercise to each of the given days. Returns [added, failed] lists of routine exercises; a failed one
  # carries its errors (usually "already on that day").
  def add_exercise(exercise, days:, **attrs)
    items = days.map { |day| routine_exercises.build(attrs.merge(exercise: exercise, day_of_week: day)) }
    items.partition(&:save)
  end

  # Copies one day's exercises onto other days. Anything already on a target day is left alone.
  def copy_day(from, to_days)
    source = scheduled_on(from)
    to_days.without(from).sum do |day|
      source.count do |item|
        routine_exercises.create(exercise: item.exercise, day_of_week: day, sets: item.sets, reps: item.reps,
                                 rep_unit: item.rep_unit, per_side: item.per_side)&.persisted?
      end
    end
  end

  # A new routine with the same schedule, named "<name> (copy)".
  def duplicate!
    name = "#{self.name} (copy)"
    count = 1
    name = "#{self.name} (copy #{count += 1})" while Routine.exists?(name: name)
    transaction do
      copy = Routine.create!(name: name)
      routine_exercises.order(:day_of_week, :order, :id).each do |item|
        copy.routine_exercises.create!(item.slice(:exercise_id, :day_of_week, :order, :sets, :reps, :rep_unit,
                                                  :per_side))
      end
      copy
    end
  end

  # The days of the week that have at least one exercise, in week order.
  def active_days
    days = routine_exercises.map(&:day_of_week).uniq
    DAYS.select { |d| days.include?(d) }
  end
end
