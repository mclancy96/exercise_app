class WorkoutsController < ApplicationController
  # One turn in the workout: an exercise, or one side of a per-side exercise.
  Step = Struct.new(:routine_exercise, :exercise, :sets, :reps, :rep_unit, :label)

  before_action :set_routine
  layout "workout"

  def show
    @day = current_day

    @routine_exercises = routine_exercises_for_day(@day)
    return redirect_no_exercises_for_day if @routine_exercises.empty?

    step, idx = step_and_idx

    @current_round_exercises = current_round_exercises_for_step(@routine_exercises, step)
    return redirect_workout_complete if @current_round_exercises.empty?

    idx = normalize_idx(idx, @current_round_exercises.size)

    @current_exercise, @next_params = current_exercise_and_next_params(@current_round_exercises,
                                                                       step, idx)
    @step = step
    @idx = idx
    @prev_params = previous_params(step, idx)
    @total_steps, @done_steps = progress_counts(step, idx)
  end

  private

  def set_routine
    @routine = Routine.find(params[:id])
  end

  def current_day
    Time.zone.today.strftime("%A").downcase
  end

  def routine_exercises_for_day(day)
    @routine.routine_exercises
            .where(day_of_week: day)
            .includes(:exercise)
            .order(:order)
  end

  def redirect_no_exercises_for_day
    redirect_to routines_path,
                notice: "No exercises scheduled for #{current_day.titleize}" and return
  end

  def step_and_idx
    step = (params[:step] || 1).to_i
    idx = (params[:idx] || 0).to_i
    [step, idx]
  end

  def current_round_exercises_for_step(routine_exercises, step)
    routine_exercises.filter_map do |routine_exercise|
      next unless routine_exercise.sets.present? && routine_exercise.sets >= step

      if routine_exercise.per_side
        [build_workout_entry(routine_exercise, "(Right)"),
         build_workout_entry(routine_exercise, "(Left)")]
      else
        build_workout_entry(routine_exercise)
      end
    end.flatten
  end

  def build_workout_entry(routine_exercise, label = nil)
    Step.new(routine_exercise, routine_exercise.exercise, routine_exercise.sets,
             routine_exercise.reps, routine_exercise.rep_unit, label)
  end

  def previous_params(step, idx)
    return { step: step, idx: idx - 1 } if idx.positive?
    return if step <= 1

    { step: step - 1, idx: current_round_exercises_for_step(@routine_exercises, step - 1).size - 1 }
  end

  # How many turns the whole workout has, and how many come before this one.
  def progress_counts(step, idx)
    rounds = @routine_exercises.map { |re| re.sets.to_i }.max.to_i
    sizes = (1..rounds).map { |round| current_round_exercises_for_step(@routine_exercises, round).size }
    [sizes.sum, sizes.first(step - 1).sum + idx]
  end

  def redirect_workout_complete
    redirect_to routines_path, notice: "Workout complete" and return
  end

  def normalize_idx(idx, size)
    idx = 0 if idx.negative?
    idx = size - 1 if idx >= size
    idx
  end

  def current_exercise_and_next_params(current_round_exercises, step, idx)
    current = current_round_exercises[idx]

    next_params = if idx + 1 < current_round_exercises.size
                    { step: step, idx: idx + 1 }
                  else
                    { step: step + 1, idx: 0 }
                  end

    [current, next_params]
  end
end
