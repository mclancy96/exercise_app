class RoutineExercise < ApplicationRecord
  include Auditable

  belongs_to :routine
  belongs_to :exercise
  validates :exercise_id, :day_of_week, :routine_id, :sets, :reps, :rep_unit, presence: true

  validates :exercise_id,
            uniqueness: { scope: %i[routine_id day_of_week],
                          message: "has already been added to this routine for that day" }

  # New ones go to the end of their day unless you say where.
  before_validation :append_to_day, on: :create

  def siblings = RoutineExercise.where(routine_id: routine_id, day_of_week: day_of_week).order(:order, :id)

  # Swap places with the neighbour above or below, renumbering the day 1..n so the order is always tidy.
  def move!(direction)
    list = siblings.to_a
    from = list.index(self)
    to = direction.to_s == "up" ? from - 1 : from + 1
    return self if from.nil? || to.negative? || to >= list.size

    list[from], list[to] = list[to], list[from]
    transaction { list.each_with_index { |item, i| item.update_columns(order: i + 1) if item.order != i + 1 } }
    self
  end

  private

  def append_to_day
    return if order.to_i.positive? || routine_id.blank? || day_of_week.blank?

    self.order = (RoutineExercise.where(routine_id: routine_id, day_of_week: day_of_week).maximum(:order) || 0) + 1
  end
end
