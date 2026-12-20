require "rails_helper"

RSpec.describe "Workout reminders", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  let(:pat) { make_user(username: "pat") }
  let(:routine) { Routine.create!(name: "Full Body") }
  let(:core) { Routine.create!(name: "Core, Abs; Obliques") }
  let(:squat) { Exercise.create!(name: "Squat") }
  let(:plank) { Exercise.create!(name: "Plank") }
  # 2026-06-10 is a Wednesday.
  let(:wednesday) { Time.zone.local(2026, 6, 10, 12, 0) }

  def schedule(routine, exercise, day, **attrs)
    RoutineExercise.create!({ routine: routine, exercise: exercise, day_of_week: day, sets: 3, reps: 12,
                              rep_unit: "reps" }.merge(attrs))
  end

  # Joins folded lines back together, like a calendar app does.
  def unfolded(ics) = ics.gsub("\r\n ", "").split("\r\n")

  def events(ics)
    unfolded(ics).slice_before("BEGIN:VEVENT").drop(1).map { |lines| lines.take_while { |l| l != "END:VEVENT" } }
  end

  describe "the settings card" do
    before { sign_in(pat) }

    it "is off at first, with nothing to subscribe to" do
      get account_path
      doc = Nokogiri::HTML(response.body)
      expect(doc.at_css("#reminders_on")["checked"]).to be_nil
      expect(doc.at_css(".reminder-link")).to be_nil
    end

    it "turns on with a time and shows the Add to Calendar link and the address" do
      patch reminder_path, params: { enabled: "1", time: "06:30" }
      expect(pat.reload).to have_attributes(reminder_time: "06:30")
      expect(pat.calendar_token).to match(/\A[A-Za-z0-9]{32}\z/)
      get account_path
      doc = Nokogiri::HTML(response.body)
      webcal = "webcal://www.example.com/calendar/#{pat.calendar_token}.ics"
      expect(doc.at_css(".reminder-link a.btn")["href"]).to eq(webcal)
      expect(doc.at_css("#calendar_url")["value"]).to eq("http://www.example.com/calendar/#{pat.calendar_token}.ics")
      expect(doc.at_css("#reminder_time")["value"]).to eq("06:30")
    end

    it "defaults to 7:00 and turns off again, keeping the link for next time" do
      patch reminder_path, params: { enabled: "1" }
      expect(pat.reload.reminder_time).to eq("07:00")
      token = pat.calendar_token
      patch reminder_path, params: { enabled: "0", time: "07:00" }
      expect(pat.reload).to have_attributes(reminder_time: nil, calendar_token: token)
    end

    it "refuses a nonsense time" do
      patch reminder_path, params: { enabled: "1", time: "25:99" }
      expect(pat.reload.reminder_time).to be_nil
      expect(flash[:alert]).to include("Reminder time")
    end

    it "makes a new link that replaces the old one" do
      patch reminder_path, params: { enabled: "1" }
      old = pat.reload.calendar_token
      post reset_reminder_path
      expect(pat.reload.calendar_token).not_to eq(old)
      get calendar_path(token: old, format: :ics)
      expect(response).to have_http_status(:not_found)
    end
  end

  describe "the feed" do
    before do
      pat.update!(reminder_time: "06:30")
      schedule(routine, squat, "monday")
      schedule(routine, plank, "monday", reps: 45, rep_unit: "seconds", order: 2)
      schedule(routine, squat, "thursday")
      schedule(core, plank, "thursday")
    end

    let(:ics) do
      travel_to(wednesday) { get calendar_path(token: pat.calendar_token!, format: :ics) }
      response.body
    end

    it "is served to a calendar app without signing in, as text/calendar" do
      ics
      expect(response).to have_http_status(:ok)
      expect(response.media_type).to eq("text/calendar")
      expect(response.headers["Cache-Control"]).to include("no-cache")
    end

    it "is a well-formed calendar with CRLF line endings, folded lines and a refresh hint" do
      expect(ics).to start_with("BEGIN:VCALENDAR\r\nVERSION:2.0\r\n")
      expect(ics).to end_with("END:VCALENDAR\r\n")
      expect(ics.scan("\n").size).to eq(ics.scan("\r\n").size)
      expect(ics.split("\r\n").map(&:bytesize).max).to be <= 75
      expect(unfolded(ics)).to include("REFRESH-INTERVAL;VALUE=DURATION:PT1H", "X-WR-CALNAME:Workouts")
    end

    it "has one repeating event per workout day, starting on the next one at the reminder time" do
      evs = events(ics)
      expect(evs.size).to eq(2)
      monday = evs.find { |e| e.include?("UID:workout-monday@exercise") }
      expect(monday).to include("DTSTART:20260615T063000", "DTEND:20260615T071500", "RRULE:FREQ=WEEKLY;BYDAY=MO")
      thursday = evs.find { |e| e.include?("UID:workout-thursday@exercise") }
      expect(thursday).to include("DTSTART:20260611T063000", "RRULE:FREQ=WEEKLY;BYDAY=TH")
    end

    it "uses floating times, so the phone's own clock and time zone apply" do
      expect(ics).not_to match(/DTSTART;TZID|DTSTART:\d{8}T\d{6}Z/)
    end

    it "starts today when today is a workout day" do
      schedule(routine, squat, "wednesday")
      travel_to(wednesday) { get calendar_path(token: pat.calendar_token!, format: :ics) }
      wed = events(response.body).find { |e| e.include?("UID:workout-wednesday@exercise") }
      expect(wed).to include("DTSTART:20260610T063000")
    end

    it "lists the routines and exercises, escaping commas, semicolons and line breaks" do
      thursday = events(ics).find { |e| e.include?("UID:workout-thursday@exercise") }
      expect(thursday).to include("SUMMARY:Workout: Core\\, Abs\\; Obliques and Full Body")
      description = thursday.find { |l| l.start_with?("DESCRIPTION:Core") }
      expect(description).to include("Plank 3 × 12 reps\\n\\nFull Body\\nSquat 3 × 12 reps")
    end

    it "has an alert at the start of every event" do
      events(ics).each do |event|
        alarm = event.drop_while { |l| l != "BEGIN:VALARM" }
        expect(alarm).to include("ACTION:DISPLAY", "TRIGGER:PT0M", "END:VALARM")
      end
    end

    it "keeps up with changes to the routines" do
      first = ics
      RoutineExercise.where(day_of_week: "thursday").destroy_all
      schedule(routine, squat, "saturday")
      travel_to(wednesday) { get calendar_path(token: pat.calendar_token!, format: :ics) }
      expect(response.body).not_to include("workout-thursday")
      expect(response.body).to include("workout-saturday")
      expect(first).to include("workout-thursday")
    end

    it "is empty while reminders are off" do
      pat.update!(reminder_time: nil)
      travel_to(wednesday) { get calendar_path(token: pat.calendar_token!, format: :ics) }
      expect(response).to have_http_status(:ok)
      expect(response.body).not_to include("BEGIN:VEVENT")
    end

    it "is a 404 for an unknown link, and never leaks another user's" do
      get calendar_path(token: "nope", format: :ics)
      expect(response).to have_http_status(:not_found)
      other = make_user(username: "sam")
      expect(other.calendar_token!).not_to eq(pat.calendar_token!)
    end
  end
end
