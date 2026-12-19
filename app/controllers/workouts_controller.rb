class WorkoutsController < ApplicationController
  # One turn in the workout: an exercise, or one side of a per-side exercise.
  Step = Struct.new(:routine_exercise, :exercise, :sets, :reps, :rep_unit, :label)

  before_action :set_workout, only: %i[show destroy]

  # History: streak, this week's numbers and every finished workout, newest first, grouped by week.
  def index
    workouts = Workout.finished.includes(:routine, :created_by).order(end_time: :desc).limit(200)
    @by_week = workouts.group_by { |w| w.end_time.in_time_zone.to_date.beginning_of_week }
    @streak = Workout.streak_for(current_user)
    @week_count = Workout.this_week.count
    @week_seconds = Workout.this_week.sum { |w| w.duration.to_f }
    @total_count = Workout.finished.count
  end

  # Tap Start: begin (or resume) today's workout for the routine, then go to the first turn.
  def create
    routine = Routine.find(params[:routine_id])
    workout = Workout.start_for(routine, current_user)
    if workout
      redirect_to workout_path(workout, step: workout.step, idx: workout.idx)
    else
      redirect_to routines_path, notice: "No exercises scheduled for #{Time.zone.today.strftime('%A')}"
    end
  end

  def show
    return render_summary if @workout.finished?

    @routine = @workout.routine
    @day = Workout::DAY_OF_WEEK[@workout.day_of_week].to_s
    @routine_exercises = @routine.scheduled_on(@day)
    return finish_workout if @routine_exercises.empty?

    step, idx = step_and_idx
    @current_round_exercises = current_round_exercises_for_step(@routine_exercises, step)
    return finish_workout if @current_round_exercises.empty?

    idx = normalize_idx(idx, @current_round_exercises.size)
    @current_exercise, @next_params = current_exercise_and_next_params(@current_round_exercises, step, idx)
    @step = step
    @idx = idx
    @prev_params = previous_params(step, idx)
    @total_steps, @done_steps = progress_counts(step, idx)
    @workout.update_columns(step: step, idx: idx, steps_total: @total_steps, steps_done: @done_steps)
    render layout: "workout"
  end

  def destroy
    @workout.destroy
    redirect_to workouts_path, notice: "Workout removed from your history."
  end

  private

  def set_workout
    @workout = Workout.find(params[:id])
  end

  def render_summary
    @streak = Workout.streak_for(@workout.created_by)
    render :summary
  end

  def finish_workout
    @workout.finish!
    redirect_to workout_path(@workout)
  end

  def step_and_idx
    [[(params[:step] || 1).to_i, 1].max, (params[:idx] || 0).to_i]
  end

  def current_round_exercises_for_step(routine_exercises, step)
    routine_exercises.filter_map do |routine_exercise|
      next unless routine_exercise.sets.present? && routine_exercise.sets >= step

      if routine_exercise.per_side
        [build_workout_entry(routine_exercise, "(Right)"), build_workout_entry(routine_exercise, "(Left)")]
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
