require "rails_helper"

RSpec.describe "Exercises, routines and their schedule", type: :request do
  before { sign_in(make_user(username: "boss", admin: true)) }

  it "answers the health check" do
    get "/up"
    expect(response).to have_http_status(:ok)
  end

  it "shows the home page" do
    get root_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Today", "Routines", "Exercises")
  end

  it "creates, edits and deletes an exercise" do
    post exercises_path, params: { exercise: { name: "Bird Dog", description: "Core", url: "" } }
    exercise = Exercise.find_by!(name: "Bird Dog")
    expect(response).to redirect_to(exercise_path(exercise))
    patch exercise_path(exercise), params: { exercise: { name: "Bird-Dog" } }
    expect(exercise.reload.name).to eq("Bird-Dog")
    get exercises_path
    expect(response.body).to include("Bird-Dog")
    expect { delete exercise_path(exercise) }.to change(Exercise, :count).by(-1)
  end

  it "creates a routine and refuses a blank name" do
    post routines_path, params: { routine: { name: "Mobility" } }
    expect(Routine.pluck(:name)).to eq(["Mobility"])
    post routines_path, params: { routine: { name: "" } }
    expect(response).to have_http_status(:unprocessable_content)
  end

  it "schedules an exercise on a day and refuses a duplicate" do
    routine = Routine.create!(name: "A")
    exercise = Exercise.create!(name: "Squat")
    params = { routine_exercise: { routine_id: routine.id, exercise_id: exercise.id,
                                   day_of_week: "monday", sets: 3, reps: 10, rep_unit: "reps",
                                   order: 1 } }
    expect { post routine_exercises_path, params: params }.to change(RoutineExercise, :count).by(1)
    expect { post routine_exercises_path, params: params }.not_to change(RoutineExercise, :count)
  end
end
