class RoutineExercise < ApplicationRecord
  include Auditable

  belongs_to :routine
  belongs_to :exercise
  validates :exercise_id, :day_of_week, :routine_id, :sets, :reps, :rep_unit, presence: true

  validates :exercise_id,
            uniqueness: { scope: %i[routine_id day_of_week],
                          message: "has already been added to this routine for that day" }
end
