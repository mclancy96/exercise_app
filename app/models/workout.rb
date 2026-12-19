# One run through a routine on one day. Started when you tap Start, finished when you complete the last turn.
class Workout < ApplicationRecord
  include Auditable

  belongs_to :routine

  DAY_OF_WEEK = %i[sunday monday tuesday wednesday thursday friday saturday].freeze
  RESUME_WINDOW = 6.hours

  scope :finished, -> { where.not(end_time: nil) }
  scope :unfinished, -> { where(end_time: nil) }
  scope :this_week, -> { finished.where(end_time: Time.zone.now.all_week) }

  def day_of_week_name
    DAY_OF_WEEK[day_of_week] if day_of_week
  end

  def finished? = end_time.present?

  def duration
    return unless start_time && end_time

    [end_time - start_time, 0].max
  end

  # A workout you quit part-way can be picked up again for a while, by whoever started it.
  def self.resumable_for(routine, user)
    unfinished.where(routine: routine, created_by_id: user&.id)
              .where(start_time: RESUME_WINDOW.ago..).order(start_time: :desc).first
  end

  # Begins a workout for today's exercises of the routine, or nil when nothing is scheduled today.
  def self.start_for(routine, user, now: Time.current)
    existing = resumable_for(routine, user)
    return existing if existing

    day = DAY_OF_WEEK[now.wday].to_s
    items = routine.scheduled_on(day)
    return if items.empty?

    create!(routine: routine, day_of_week: now.wday, start_time: now, steps_total: steps_in(items),
            exercise_count: items.size, set_count: items.sum { |i| i.sets.to_i })
  end

  # Turns in a workout: every set of every exercise, counting a per-side exercise twice.
  def self.steps_in(items)
    items.sum { |i| i.sets.to_i * (i.per_side ? 2 : 1) }
  end

  def finish!(now: Time.current)
    return self if finished?

    update!(end_time: now, steps_done: steps_total.to_i)
    self
  end

  # Consecutive days with a finished workout, ending today (or yesterday if you haven't trained yet today).
  def self.streak_for(user, today: Time.zone.today)
    days = finished.where(created_by_id: user&.id).pluck(:end_time).map { |t| t.in_time_zone.to_date }.uniq.to_set
    day = days.include?(today) ? today : today - 1
    count = 0
    while days.include?(day)
      count += 1
      day -= 1
    end
    count
  end
end
