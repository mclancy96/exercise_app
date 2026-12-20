require "rails_helper"

RSpec.describe "Routine builder", type: :request do
  let(:admin) { make_user(username: "boss", admin: true) }
  let(:routine) { Routine.create!(name: "Full Body") }
  let!(:squat) { Exercise.create!(name: "Squat") }
  let!(:plank) { Exercise.create!(name: "Plank") }
  let!(:lunge) { Exercise.create!(name: "Lunge") }

  before { sign_in(admin) }

  def add(exercise, day, **attrs)
    RoutineExercise.create!({ routine: routine, exercise: exercise, day_of_week: day, sets: 3, reps: 10,
                              rep_unit: "reps" }.merge(attrs))
  end

  def order_on(day) = routine.scheduled_on(day).map { |i| i.exercise.name }

  describe "creating a routine" do
    it "goes straight to the builder" do
      post routines_path, params: { routine: { name: "Legs" } }
      expect(response).to redirect_to(edit_routine_path(Routine.find_by!(name: "Legs")))
    end

    it "shows a bad name as readable text" do
      post routines_path, params: { routine: { name: "" } }
      expect(response).to have_http_status(:unprocessable_content)
      expect(Nokogiri::HTML(response.body).at_css(".form-error").text).to include("Name")
    end
  end

  describe "the builder page" do
    it "shows all seven days, with rest days and a form to add more" do
      add(squat, "monday")
      get edit_routine_path(routine)
      doc = Nokogiri::HTML(response.body)
      expect(doc.css("section.day-card").map { |s| s["id"] }).to eq(Routine::DAYS.map { |d| "day-#{d}" })
      expect(doc.css("#day-tuesday .rest-note")).not_to be_empty
      expect(doc.css("#day-monday .row").size).to eq(1)
      expect(doc.css("#add .pick-row").size).to eq(3)
      expect(doc.css("#add input[name='days[]']").map { |i| i["value"] }).to eq(Routine::DAYS)
    end

    it "preselects the day you tapped Add on" do
      get edit_routine_path(routine, day: "thursday")
      checked = Nokogiri::HTML(response.body).css("#add input[name='days[]'][checked]").map { |i| i["value"] }
      expect(checked).to eq(["thursday"])
    end

    it "offers what each exercise was last set to, so adding it again starts from the same numbers" do
      add(plank, "friday", sets: 4, reps: 45, rep_unit: "seconds", per_side: true)
      get edit_routine_path(routine)
      doc = Nokogiri::HTML(response.body)
      plank_radio = doc.at_css("#add input[type=radio][data-unit='seconds']")
      expect(plank_radio.attributes.slice("data-sets", "data-reps", "data-per-side").transform_values(&:value))
        .to eq("data-sets" => "4", "data-reps" => "45", "data-per-side" => "1")
      squat_radio = doc.css("#add input[type=radio]").find { |r| r["value"] == squat.id.to_s }
      expect(squat_radio["data-sets"]).to eq("3")
      expect(squat_radio["data-reps"]).to eq("12")
    end
  end

  describe "adding exercises" do
    let(:base) do
      { routine_exercise: { routine_id: routine.id, exercise_id: squat.id, sets: 3, reps: 12, rep_unit: "reps",
                            per_side: "0" } }
    end

    it "adds to several days at once, at the end of each day" do
      add(plank, "monday")
      post routine_exercises_path, params: base.merge(days: %w[monday wednesday friday])
      expect(order_on("monday")).to eq(%w[Plank Squat])
      expect(order_on("wednesday")).to eq(%w[Squat])
      expect(order_on("friday")).to eq(%w[Squat])
      expect(flash[:notice]).to include("Monday, Wednesday, and Friday")
    end

    it "numbers new exercises 1, 2, 3 without asking" do
      post routine_exercises_path, params: base.merge(days: ["monday"])
      post routine_exercises_path,
           params: { routine_exercise: base[:routine_exercise].merge(exercise_id: plank.id), days: ["monday"] }
      expect(routine.routine_exercises.order(:order).pluck(:order)).to eq([1, 2])
    end

    it "skips days where it's already scheduled and says so, while adding the rest" do
      add(squat, "monday")
      post routine_exercises_path, params: base.merge(days: %w[monday tuesday])
      expect(RoutineExercise.where(exercise: squat).pluck(:day_of_week)).to match_array(%w[monday tuesday])
      expect(flash[:notice]).to include("added to Tuesday", "Already on Monday")
    end

    it "explains when nothing was added" do
      add(squat, "monday")
      post routine_exercises_path, params: base.merge(days: ["monday"])
      expect(flash[:alert]).to eq("Already on Monday.")
    end

    it "needs a day and an exercise" do
      post routine_exercises_path, params: base
      expect(flash[:alert]).to eq("Pick at least one day.")
      post routine_exercises_path, params: { routine_exercise: { routine_id: routine.id }, days: ["monday"] }
      expect(flash[:alert]).to eq("Pick an exercise.")
    end

    it "ignores made-up days" do
      post routine_exercises_path, params: base.merge(days: %w[funday monday])
      expect(RoutineExercise.pluck(:day_of_week)).to eq(["monday"])
    end

    it "still accepts a single day_of_week" do
      post routine_exercises_path, params: { routine_exercise: base[:routine_exercise].merge(day_of_week: "sunday") }
      expect(order_on("sunday")).to eq(["Squat"])
    end
  end

  describe "reordering" do
    let!(:a) { add(squat, "monday") }
    let!(:b) { add(plank, "monday") }
    let!(:c) { add(lunge, "monday") }

    it "moves an exercise up or down a place" do
      patch move_routine_exercise_path(c, direction: "up")
      expect(order_on("monday")).to eq(%w[Squat Lunge Plank])
      patch move_routine_exercise_path(a, direction: "down")
      expect(order_on("monday")).to eq(%w[Lunge Squat Plank])
      expect(routine.scheduled_on("monday").map(&:order)).to eq([1, 2, 3])
    end

    it "does nothing at the ends" do
      patch move_routine_exercise_path(a, direction: "up")
      patch move_routine_exercise_path(c, direction: "down")
      expect(order_on("monday")).to eq(%w[Squat Plank Lunge])
    end

    it "disables the buttons that can't move" do
      get edit_routine_path(routine)
      rows = Nokogiri::HTML(response.body).css("#day-monday .row")
      disabled = rows.map { |r| r.css("button[disabled]").map { |b| b["aria-label"] } }
      expect(disabled).to eq([["Move Squat up"], [], ["Move Lunge down"]])
    end

    it "closes the gap when one is removed" do
      delete routine_exercise_path(b)
      expect(routine.scheduled_on("monday").map(&:order)).to eq([1, 2])
    end

    it "keeps days separate" do
      add(squat, "tuesday")
      patch move_routine_exercise_path(c, direction: "up")
      expect(order_on("tuesday")).to eq(["Squat"])
    end
  end

  describe "editing one entry" do
    it "changes the numbers, the day and the position" do
      item = add(squat, "monday")
      patch routine_exercise_path(item), params: { routine_exercise: { day_of_week: "friday", sets: 5, reps: 5,
                                                                       rep_unit: "reps", order: 1, per_side: "1" } }
      expect(response).to redirect_to(edit_routine_path(routine, anchor: "day-friday"))
      expect(item.reload).to have_attributes(day_of_week: "friday", sets: 5, per_side: true)
    end

    it "shows the edit screen with the units it already has, even unusual ones" do
      item = add(squat, "monday", rep_unit: "cycles")
      get edit_routine_exercise_path(item)
      expect(Nokogiri::HTML(response.body).at_css("input[name='routine_exercise[rep_unit]']")["value"]).to eq("cycles")
    end

    it "shows what's wrong, readably" do
      item = add(squat, "monday")
      patch routine_exercise_path(item), params: { routine_exercise: { sets: "" } }
      expect(response).to have_http_status(:unprocessable_content)
      expect(Nokogiri::HTML(response.body).at_css(".form-error").text).to include("Sets")
    end
  end

  describe "copying a day" do
    it "copies the exercises with their numbers onto other days, leaving what's already there" do
      add(squat, "monday", sets: 5, reps: 5)
      add(plank, "monday", reps: 30, rep_unit: "seconds")
      add(plank, "wednesday")
      post copy_day_routine_path(routine), params: { from: "monday", to: %w[wednesday friday] }
      expect(order_on("wednesday")).to eq(%w[Plank Squat])
      expect(order_on("friday")).to eq(%w[Squat Plank])
      expect(RoutineExercise.find_by(day_of_week: "friday", exercise: squat)).to have_attributes(sets: 5, reps: 5)
      expect(flash[:notice]).to include("Copied 3 exercises")
    end

    it "asks for a target day" do
      add(squat, "monday")
      post copy_day_routine_path(routine), params: { from: "monday" }
      expect(flash[:alert]).to eq("Pick a day to copy to.")
    end
  end

  describe "making a copy of a routine" do
    it "copies the whole schedule under a new name, and leaves the original alone" do
      add(squat, "monday", sets: 4)
      add(plank, "friday", per_side: true)
      expect { post duplicate_routine_path(routine) }.to change(Routine, :count).by(1)
      copy = Routine.find_by!(name: "Full Body (copy)")
      expect(response).to redirect_to(edit_routine_path(copy))
      expect(copy.routine_exercises.map { |i| [i.exercise.name, i.day_of_week, i.sets, i.per_side] })
        .to match_array([["Squat", "monday", 4, false], ["Plank", "friday", 3, true]])
      expect(routine.routine_exercises.count).to eq(2)
    end

    it "finds a free name each time" do
      post duplicate_routine_path(routine)
      post duplicate_routine_path(routine)
      expect(Routine.pluck(:name)).to match_array(["Full Body", "Full Body (copy)", "Full Body (copy 2)"])
    end
  end
end
