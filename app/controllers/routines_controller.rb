class RoutinesController < ApplicationController
  before_action :set_routine, only: %i[show edit update destroy copy_day duplicate]

  def index
    @routines = Routine.includes(:routine_exercises).order(Arel.sql("LOWER(name)"))
  end

  def show
    @today = Time.zone.today.strftime("%A").downcase
  end

  def new
    @routine = Routine.new
  end

  # The builder: seven days, each with its exercises, and one form to add more.
  def edit
    @day = Routine::DAYS.include?(params[:day]) ? params[:day] : nil
    @routine_exercise = RoutineExercise.new(routine: @routine, day_of_week: @day)
    @exercises = Exercise.order(Arel.sql("LOWER(name)"))
    @last_used = last_used_by_exercise
  end

  def create
    @routine = Routine.new(routine_params)
    if @routine.save
      redirect_to edit_routine_path(@routine), notice: "Routine created. Now add exercises to its days."
    else
      render :new, status: :unprocessable_content
    end
  end

  def update
    if @routine.update(routine_params)
      redirect_to edit_routine_path(@routine), notice: "Renamed.", status: :see_other
    else
      @day = nil
      @routine_exercise = RoutineExercise.new(routine: @routine)
      @exercises = Exercise.order(Arel.sql("LOWER(name)"))
      @last_used = last_used_by_exercise
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    @routine.destroy!
    redirect_to routines_path, notice: "Routine deleted.", status: :see_other
  end

  # Copy one day's exercises onto other days.
  def copy_day
    from = params[:from].to_s
    to = Routine::DAYS & Array(params[:to]).map(&:to_s)
    return redirect_to(edit_routine_path(@routine, anchor: "day-#{from}"), alert: "Pick a day to copy to.") if to.empty?

    count = @routine.copy_day(from, to)
    message = "Copied #{count} #{'exercise'.pluralize(count)} from #{from.titleize} " \
              "to #{to.map(&:titleize).to_sentence}."
    redirect_to edit_routine_path(@routine, anchor: "day-#{to.first}"), status: :see_other, notice: message
  end

  def duplicate
    copy = @routine.duplicate!
    redirect_to edit_routine_path(copy), notice: "Copied as “#{copy.name}”.", status: :see_other
  end

  private

  def set_routine
    @routine = Routine.find(params.expect(:id))
  end

  def routine_params
    params.expect(routine: [:name])
  end

  # What each exercise was last set to, so adding it again starts from the same numbers.
  def last_used_by_exercise
    RoutineExercise.order(:id).each_with_object({}) { |re, hash| hash[re.exercise_id] = re }
  end
end
