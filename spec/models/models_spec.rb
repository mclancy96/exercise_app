require "rails_helper"

RSpec.describe "Models" do
  let(:routine) { Routine.create!(name: "Full Body") }
  let(:exercise) { Exercise.create!(name: "Push Up") }

  def schedule(day: "monday", **attrs)
    RoutineExercise.new({ routine: routine, exercise: exercise, day_of_week: day,
                          sets: 3, reps: 10, rep_unit: "reps" }.merge(attrs))
  end

  it "needs a unique routine name" do
    routine
    expect(Routine.new(name: "Full Body")).not_to be_valid
    expect(Routine.new(name: "")).not_to be_valid
  end

  it "needs sets, reps, a unit and a day on a scheduled exercise" do
    expect(schedule).to be_valid
    %i[sets reps rep_unit day_of_week].each do |field|
      expect(schedule(field => nil)).not_to be_valid, "#{field} should be required"
    end
  end

  it "won't schedule the same exercise twice on one day, but allows other days" do
    schedule.save!
    expect(schedule).not_to be_valid
    expect(schedule(day: "tuesday")).to be_valid
  end

  it "names a workout's day" do
    expect(Workout.new(day_of_week: 3).day_of_week_name).to eq(:wednesday)
  end
end
