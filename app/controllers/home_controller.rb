# "Today": what's scheduled for today across all routines, and what's coming next.
class HomeController < ApplicationController
  def show
    @today = Time.zone.today
    @day = @today.strftime("%A").downcase
    scheduled = RoutineExercise.includes(:routine, :exercise).order(:order, :id)
    @todays = scheduled.select { |re| re.day_of_week == @day }.group_by(&:routine)
    @counts = RoutineExercise.group(:day_of_week).count
    @next_day = next_scheduled_day
    @resumable = @todays.keys.to_h { |routine| [routine.id, Workout.resumable_for(routine, current_user)] }.compact
    @streak = Workout.streak_for(current_user)
    @week_count = Workout.this_week.count
  end

  private

  # The next day after today that has anything scheduled, with its routines' names.
  def next_scheduled_day
    order = Routine::DAYS.rotate(Routine::DAYS.index(@day) + 1)
    day = order.find { |d| @counts[d].to_i.positive? && d != @day } || order.find { |d| @counts[d].to_i.positive? }
    return unless day && day != @day

    names = Routine.joins(:routine_exercises).where(routine_exercises: { day_of_week: day }).distinct.pluck(:name)
    { day: day, routines: names }
  end
end
