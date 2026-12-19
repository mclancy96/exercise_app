require "rails_helper"

RSpec.describe "Workouts", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  let(:pat) { make_user(username: "pat") }
  before { sign_in(pat) }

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

  def start!
    post routine_workouts_path(routine)
    Workout.order(:id).last
  end

  it "goes back to the routines with a notice when nothing is scheduled today" do
    add(squat, order: 1, day: "friday")
    travel_to(wednesday) { post routine_workouts_path(routine) }
    expect(response).to redirect_to(routines_path)
    expect(flash[:notice]).to include("Wednesday")
    expect(Workout.count).to eq(0)
  end

  describe "starting" do
    it "records who started it, when, and what was planned" do
      add(squat, order: 1)
      add(lunge, order: 2, sets: 1, per_side: true)
      travel_to(wednesday) do
        workout = start!
        expect(response).to redirect_to(workout_path(workout, step: 1, idx: 0))
        expect(workout).to have_attributes(routine: routine, created_by: pat, day_of_week: 3, start_time: wednesday,
                                           end_time: nil, exercise_count: 2, set_count: 3, steps_total: 4)
      end
    end

    it "picks up an unfinished workout instead of starting a second one" do
      add(squat, order: 1)
      travel_to(wednesday) do
        first = start!
        get workout_path(first, step: 2, idx: 0)
        travel 1.hour
        post routine_workouts_path(routine)
        expect(Workout.count).to eq(1)
        expect(response).to redirect_to(workout_path(first, step: 2, idx: 0))
      end
    end

    it "starts fresh once the old one is more than six hours old, or belongs to someone else" do
      add(squat, order: 1)
      travel_to(wednesday) do
        start!
        travel 7.hours
        post routine_workouts_path(routine)
        expect(Workout.count).to eq(2)
      end
      travel_to(wednesday + 8.hours) do
        sign_in(make_user(username: "sam"))
        post routine_workouts_path(routine)
        expect(Workout.count).to eq(3)
      end
    end

    it "decides 'today' in the app's time zone (New York by default), not UTC" do
      add(squat, order: 1, day: "wednesday")
      # 03:00 UTC on Thursday is still 11pm Wednesday in New York.
      travel_to(Time.utc(2026, 6, 11, 3, 0)) do
        workout = start!
        follow_redirect!
        expect(workout.day_of_week).to eq(3)
        expect(response.body).to include("Wednesday")
      end
    end
  end

  describe "stepping through" do
    it "walks today's exercises, then the next round, then finishes with a summary" do
      add(squat, order: 1)
      add(plank, order: 2, sets: 1, reps: 30, unit: "seconds")
      travel_to(wednesday) do
        workout = start!
        get workout_path(workout)
        expect(response.body).to include("Squat", "Round 1")
        get workout_path(workout, step: 1, idx: 1)
        expect(response.body).to include("Plank", "workout-timer")
        # Round 2 only has the exercise that has 2 sets.
        get workout_path(workout, step: 2, idx: 0)
        expect(response.body).to include("Squat", "Round 2")
        expect(workout.reload).to have_attributes(step: 2, idx: 0, steps_done: 2, end_time: nil)

        travel 40.minutes
        get workout_path(workout, step: 3, idx: 0)
        expect(response).to redirect_to(workout_path(workout))
        expect(workout.reload).to have_attributes(end_time: Time.current, steps_done: 3)
        follow_redirect!
        expect(response.body).to include("Workout complete", "40 min")
      end
    end

    it "splits a per-side exercise into a right and a left turn" do
      add(lunge, order: 1, sets: 1, per_side: true)
      travel_to(wednesday) do
        workout = start!
        get workout_path(workout)
        expect(response.body).to include("Lunge").and include("Right")
        expect(response.body).not_to include("Left")
        get workout_path(workout, step: 1, idx: 1)
        expect(response.body).to include("Lunge").and include("Left")
      end
    end

    it "keeps the exercises it started with if the routine changes midway, finishing cleanly if they're gone" do
      item = add(squat, order: 1)
      travel_to(wednesday) do
        workout = start!
        item.destroy
        get workout_path(workout)
        expect(response).to redirect_to(workout_path(workout))
        expect(workout.reload).to be_finished
      end
    end

    it "doesn't change a finished workout when it is opened again" do
      add(squat, order: 1)
      travel_to(wednesday) do
        workout = start!
        get workout_path(workout, step: 3)
        finished_at = workout.reload.end_time
        travel 1.day
        get workout_path(workout, step: 1, idx: 0)
        expect(response.body).to include("Workout complete")
        expect(workout.reload.end_time).to eq(finished_at)
      end
    end
  end

  describe "history" do
    def finished_workout(at:, minutes: 30, by: pat)
      Workout.create!(routine: routine, created_by: by, day_of_week: at.wday, start_time: at - minutes.minutes,
                      end_time: at, set_count: 6, exercise_count: 3, steps_total: 6, steps_done: 6)
    end

    it "lists finished workouts by week with this week's numbers" do
      finished_workout(at: wednesday)
      finished_workout(at: wednesday - 1.day, minutes: 45)
      finished_workout(at: wednesday - 9.days)
      Workout.create!(routine: routine, day_of_week: 3, start_time: wednesday) # unfinished: not listed
      travel_to(wednesday) { get workouts_path }
      doc = Nokogiri::HTML(response.body)
      expect(doc.css(".history-row").size).to eq(3)
      expect(doc.css(".history-week h3").map { |h| h.text.squish }).to eq(
        ["This week 2 workouts · 1 h 15 min", "Last week 1 workout · 30 min"]
      )
      expect(response.body).to include("pat", "6 sets")
    end

    it "shows an empty state, under the Today tab" do
      get workouts_path
      expect(response.body).to include("No workouts yet")
      active = Nokogiri::HTML(response.body).css("nav.tabbar a.active").map { |t| t.text.strip }
      expect(active).to eq(["Today"])
    end

    it "removes a workout from history" do
      workout = finished_workout(at: wednesday)
      expect { delete workout_path(workout) }.to change(Workout, :count).by(-1)
      expect(response).to redirect_to(workouts_path)
    end
  end

  describe "streak" do
    let(:today) { Date.new(2026, 6, 10) }

    def trained(on)
      Workout.create!(routine: routine, created_by: pat, day_of_week: on.wday, start_time: on.in_time_zone + 9.hours,
                      end_time: on.in_time_zone + 10.hours)
    end

    it "counts consecutive days ending today" do
      [today, today - 1, today - 2, today - 4].each { |d| trained(d) }
      expect(Workout.streak_for(pat, today: today)).to eq(3)
    end

    it "keeps the streak alive until you've missed a whole day" do
      [today - 1, today - 2].each { |d| trained(d) }
      expect(Workout.streak_for(pat, today: today)).to eq(2)
      expect(Workout.streak_for(pat, today: today + 1)).to eq(0)
    end

    it "is yours alone, and zero with no workouts" do
      trained(today)
      expect(Workout.streak_for(make_user(username: "sam"), today: today)).to eq(0)
      expect(Workout.streak_for(nil, today: today)).to eq(0)
    end
  end

  describe "Today" do
    it "offers Resume for a workout you quit, and shows your streak and the week's count" do
      add(squat, order: 1)
      travel_to(wednesday) do
        start!
        get root_path
        expect(Nokogiri::HTML(response.body).at_css(".today-card button").text).to include("Resume")
        stats = Nokogiri::HTML(response.body).css(".stats-card .stat").map { |n| n.css("strong, span").map(&:text) }
        expect(stats).to eq([["0", "day streak"], ["0", "this week"]])
      end
    end
  end
end
