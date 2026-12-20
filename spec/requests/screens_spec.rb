require "rails_helper"

RSpec.describe "Screens", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  let(:admin) { make_user(username: "boss", admin: true) }
  let(:routine) { Routine.create!(name: "Full Body") }
  let(:squat) { Exercise.create!(name: "Squat", description: "Legs", url: "https://example.com/squat.gif") }
  let(:plank) { Exercise.create!(name: "Plank", url: "javascript:alert(1)") }
  let(:wednesday) { Time.zone.local(2026, 6, 10, 12, 0) } # a Wednesday

  def add(exercise, day, order: 1, **attrs)
    RoutineExercise.create!({ routine: routine, exercise: exercise, day_of_week: day, order: order,
                              sets: 3, reps: 12, rep_unit: "reps" }.merge(attrs))
  end

  before { sign_in(admin) }

  describe "Today" do
    it "lists today's routines with a Start button and the week at a glance" do
      add(squat, "wednesday")
      add(plank, "wednesday", order: 2, sets: 2, reps: 30, rep_unit: "seconds")
      add(squat, "friday")
      travel_to(wednesday) { get root_path }
      doc = Nokogiri::HTML(response.body)
      expect(doc.at_css(".today-card h2").text).to eq("Full Body")
      expect(doc.at_css(".today-card .muted").text).to include("2 exercises", "5 sets")
      expect(doc.at_css(".today-card form")["action"]).to eq(routine_workouts_path(routine))
      expect(doc.at_css(".today-card button").text).to include("Start")
      expect(doc.css(".week-day").size).to eq(7)
      expect(doc.at_css(".week-day.is-today .week-name").text).to eq("Wed")
      expect(doc.css(".week-day.has-work").size).to eq(2)
    end

    it "says it's a rest day and what's next" do
      add(squat, "friday")
      travel_to(wednesday) { get root_path }
      expect(response.body).to include("Nothing scheduled today", "Friday", "Full Body")
    end

    it "gives a hint when nothing is scheduled at all" do
      travel_to(wednesday) { get root_path }
      expect(response.body).to include("Nothing scheduled today", "Add exercises to a routine")
    end
  end

  describe "Routines" do
    it "shows each routine's days and exercise count" do
      add(squat, "monday")
      add(plank, "wednesday")
      get routines_path
      doc = Nokogiri::HTML(response.body)
      expect(doc.at_css(".routine-card h2").text).to eq("Full Body")
      expect(doc.css(".routine-card .day-chip.on").size).to eq(2)
      expect(response.body).to include("2 exercises")
    end

    it "groups a routine's schedule by day in week order and formats each dose" do
      add(plank, "friday", sets: 2, reps: 30, rep_unit: "seconds")
      add(squat, "monday", per_side: true)
      get routine_path(routine)
      body = response.body
      expect(body.index("Monday")).to be < body.index("Friday")
      expect(body).to include("3 × 12 reps/side", "2 × 30 seconds")
    end

    it "removes an exercise from a routine, and deletes a routine with its schedule" do
      item = add(squat, "monday")
      delete routine_exercise_path(item)
      expect(RoutineExercise.count).to eq(0)
      add(squat, "monday")
      expect { delete routine_path(routine) }.to change(Routine, :count).by(-1)
      expect(RoutineExercise.count).to eq(0)
    end

    it "shows why a schedule entry couldn't be added" do
      post routine_exercises_path, params: { routine_exercise: { routine_id: routine.id, exercise_id: squat.id,
                                                                 day_of_week: "monday" } }
      expect(response).to redirect_to(edit_routine_path(routine, day: "monday", anchor: "add"))
      follow_redirect!
      expect(response.body).to include("Sets can&#39;t be blank")
    end
  end

  describe "Exercises" do
    it "lists exercises alphabetically with a thumbnail only for real web addresses" do
      squat
      plank
      get exercises_path
      doc = Nokogiri::HTML(response.body)
      expect(doc.css("#exercises strong").map(&:text)).to eq(%w[Plank Squat])
      expect(doc.css("#exercises img").map { |i| i["src"] }).to eq(["https://example.com/squat.gif"])
    end

    it "won't delete an exercise that's in a routine, and says so" do
      add(squat, "monday")
      expect { delete exercise_path(squat) }.not_to change(Exercise, :count)
      follow_redirect!
      expect(response.body).to include("routine exercises exist")
    end

    it "needs a name" do
      post exercises_path, params: { exercise: { name: "" } }
      expect(response).to have_http_status(:unprocessable_content)
    end
  end

  describe "Me and the app shell" do
    it "has the appearance switch and a sign-out" do
      get account_path
      doc = Nokogiri::HTML(response.body)
      expect(doc.css("[data-controller=theme] button").map { |b| b["data-theme"] }).to eq(%w[system light dark])
      expect(response.body).to include("Sign out", "Manage users")
    end

    it "serves a Home Screen manifest and the theme script on every page" do
      get pwa_manifest_path(format: :json)
      expect(JSON.parse(response.body)).to include("short_name" => "Exercise", "display" => "standalone")
      get root_path
      expect(response.body).to include("exercise.theme", 'rel="manifest"', "apple-touch-icon")
    end

    it "shows the same tabs everywhere, with the current one marked" do
      get routines_path
      tabs = Nokogiri::HTML(response.body).css("nav.tabbar a")
      expect(tabs.map { |t| t.text.strip }).to eq(%w[Today Routines Exercises Me])
      expect(tabs.select { |t| t["class"].include?("active") }.map { |t| t.text.strip }).to eq(["Routines"])
    end
  end

  describe "Workout screen" do
    it "shows progress, the dose, a back button after the first turn, and keeps the screen awake" do
      add(squat, "wednesday", sets: 2)
      add(plank, "wednesday", order: 2, sets: 2, reps: 30, rep_unit: "seconds")
      travel_to(wednesday) do
        post routine_workouts_path(routine)
        workout = Workout.last
        follow_redirect!
        doc = Nokogiri::HTML(response.body)
        expect(doc.at_css(".wk-count").text).to eq("1 / 4")
        expect(doc.at_css("[data-controller=wake-lock]")).to be_present
        expect(doc.at_css(".wk-actions a.btn-ghost")).to be_nil

        get workout_path(workout, step: 1, idx: 1)
        doc = Nokogiri::HTML(response.body)
        expect(doc.at_css(".wk-count").text).to eq("2 / 4")
        expect(doc.at_css(".wk-timer")["data-duration"]).to eq("30")
        expect(doc.at_css(".wk-actions a.btn-ghost")["href"]).to eq(workout_path(workout, step: 1, idx: 0))

        get workout_path(workout, step: 2, idx: 0)
        back = Nokogiri::HTML(response.body).at_css(".wk-actions a.btn-ghost")
        expect(back["href"]).to eq(workout_path(workout, step: 1, idx: 1))
        expect(response.body).not_to include("tabbar")
      end
    end

    it "keeps Turbo from prefetching the next turn, since opening a turn saves your place" do
      add(squat, "wednesday", sets: 2)
      travel_to(wednesday) do
        post routine_workouts_path(routine)
        follow_redirect!
        links = Nokogiri::HTML(response.body).css(".wk-actions a")
        expect(links).not_to be_empty
        expect(links.map { |a| a["data-turbo-prefetch"] }.uniq).to eq(["false"])
      end
    end
  end
end
