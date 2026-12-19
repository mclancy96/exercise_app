require "rails_helper"

RSpec.describe "Workouts", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  before { sign_in(make_user(username: "pat")) }

  let(:routine) { Routine.create!(name: "Full Body") }
  let(:squat) { Exercise.create!(name: "Squat", description: "Legs") }
  let(:plank) { Exercise.create!(name: "Plank") }
  let(:lunge) { Exercise.create!(name: "Lunge") }
  # 2026-06-10 is a Wednesday.
  let(:wednesday) { Time.zone.local(2026, 6, 10, 12, 0) }

  def add(exercise, order:, day: "wednesday", unit: "reps", **attrs)
    RoutineExercise.create!({ routine: routine, exercise: exercise, day_of_week: day, order: order,
                              sets: 2, reps: 10, rep_unit: unit }.merge(attrs))
  end

  it "goes back to the routines with a notice when nothing is scheduled today" do
    add(squat, order: 1, day: "friday")
    travel_to(wednesday) { get workout_routine_path(routine) }
    expect(response).to redirect_to(routines_path)
    expect(flash[:notice]).to include("Wednesday")
  end

  it "steps through today's exercises, then the next round, then finishes" do
    add(squat, order: 1)
    add(plank, order: 2, sets: 1, reps: 30, unit: "seconds")
    travel_to(wednesday) do
      get workout_routine_path(routine)
      expect(response.body).to include("Squat", "Round 1")
      get workout_routine_path(routine, step: 1, idx: 1)
      expect(response.body).to include("Plank", "workout-timer")
      # Round 2 only has the exercise that has 2 sets.
      get workout_routine_path(routine, step: 2, idx: 0)
      expect(response.body).to include("Squat", "Round 2")
      get workout_routine_path(routine, step: 3, idx: 0)
      expect(response).to redirect_to(routines_path)
      expect(flash[:notice]).to eq("Workout complete")
    end
  end

  it "splits a per-side exercise into a right and a left turn" do
    add(lunge, order: 1, sets: 1, per_side: true)
    travel_to(wednesday) do
      get workout_routine_path(routine)
      expect(response.body).to include("Lunge").and include("Right")
      expect(response.body).not_to include("Left")
      get workout_routine_path(routine, step: 1, idx: 1)
      expect(response.body).to include("Lunge").and include("Left")
    end
  end

  it "decides 'today' in the app's time zone (New York by default), not UTC" do
    add(squat, order: 1, day: "wednesday")
    # 03:00 UTC on Thursday is still 11pm Wednesday in New York.
    travel_to(Time.utc(2026, 6, 11, 3, 0)) { get workout_routine_path(routine) }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Wednesday")
  end
end
