class RoutineExercisesController < ApplicationController
  before_action :set_routine_exercise, only: %i[edit update destroy move]

  def edit; end

  # Adds an exercise to one or more days at once (days[]), or to a single day (routine_exercise[day_of_week]).
  def create
    routine = Routine.find(params.dig(:routine_exercise, :routine_id))
    days = chosen_days
    return back_to_builder(routine, alert: "Pick at least one day.") if days.empty?

    exercise = Exercise.find_by(id: params.dig(:routine_exercise, :exercise_id))
    return back_to_builder(routine, alert: "Pick an exercise.", day: days.first) unless exercise

    added, failed = routine.add_exercise(exercise, days: days, **item_attrs)
    back_to_builder(routine, day: (added.first || routine.routine_exercises.build(day_of_week: days.first)).day_of_week,
                             **add_message(exercise, added, failed))
  end

  def update
    if @routine_exercise.update(routine_exercise_params)
      redirect_to edit_routine_path(@routine_exercise.routine, anchor: "day-#{@routine_exercise.day_of_week}"),
                  notice: "Saved.", status: :see_other
    else
      render :edit, status: :unprocessable_content
    end
  end

  def move
    @routine_exercise.move!(params[:direction])
    redirect_to edit_routine_path(@routine_exercise.routine, anchor: "day-#{@routine_exercise.day_of_week}"),
                status: :see_other
  end

  def destroy
    routine = @routine_exercise.routine
    @routine_exercise.destroy!
    @routine_exercise.siblings.each_with_index { |item, i| item.update_columns(order: i + 1) }
    redirect_to edit_routine_path(routine, anchor: "day-#{@routine_exercise.day_of_week}"),
                notice: "#{@routine_exercise.exercise.name} removed.", status: :see_other
  end

  private

  def set_routine_exercise
    @routine_exercise = RoutineExercise.find(params.expect(:id))
  end

  def chosen_days
    Array(params[:days]).presence&.then { |days| Routine::DAYS & days.map(&:to_s) } ||
      (Array(params.dig(:routine_exercise, :day_of_week).presence).map(&:to_s) & Routine::DAYS)
  end

  def item_attrs
    attrs = params.require(:routine_exercise).permit(:sets, :reps, :rep_unit, :per_side).to_h.symbolize_keys
    attrs[:per_side] = ActiveModel::Type::Boolean.new.cast(Array(attrs[:per_side]).reject(&:blank?).last) || false
    attrs
  end

  def routine_exercise_params
    permitted = params.require(:routine_exercise).permit(:exercise_id, :day_of_week, :order, :sets, :reps, :rep_unit,
                                                         :per_side)
    if params.dig(:routine_exercise, :per_side).present?
      permitted[:per_side] =
        ActiveModel::Type::Boolean.new.cast(Array(params[:routine_exercise][:per_side]).reject(&:blank?).last) || false
    end
    permitted
  end

  def add_message(exercise, added, failed)
    parts = []
    parts << "#{exercise.name} added to #{days_sentence(added)}." if added.any?
    duplicates, other = failed.partition { |i| i.errors.of_kind?(:exercise_id, :taken) }
    parts << "Already on #{days_sentence(duplicates)}." if duplicates.any?
    parts << other.flat_map { |i| i.errors.full_messages }.uniq.to_sentence if other.any?
    { (added.any? ? :notice : :alert) => parts.join(" ") }
  end

  def days_sentence(items) = items.map { |i| i.day_of_week.titleize }.to_sentence

  def back_to_builder(routine, day: nil, **flash_opts)
    redirect_to edit_routine_path(routine, day: day, anchor: day ? "add" : nil), **flash_opts
  end
end
