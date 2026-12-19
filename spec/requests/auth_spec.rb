require "rails_helper"

RSpec.describe "Sign in, setup and permissions", type: :request do
  let(:admin) { make_user(username: "boss", admin: true) }
  let(:member) { make_user(username: "pat") }

  # The users migration leaves user 1 as a placeholder admin without a password.
  def placeholder
    User.new(id: 1, username: "admin", email: "admin@localhost", admin: true).tap do |u|
      u.save!(validate: false)
    end
  end

  describe "first-run setup" do
    before { placeholder }

    it "sends everything to setup until the first account exists" do
      get exercises_path
      expect(response).to redirect_to(new_setup_path)
      get new_session_path
      expect(response).to redirect_to(new_setup_path)
    end

    it "lets you claim user 1 as the admin, which keeps everything already created" do
      exercise = Exercise.create!(name: "Old Squat", created_by_id: 1)
      post setup_path, params: { user: { username: "mike", email: "Mike@Example.com", password: "password123",
                                         password_confirmation: "password123" } }
      expect(response).to redirect_to(root_path)
      user = User.find(1)
      expect(user).to have_attributes(username: "mike", email: "mike@example.com", admin: true)
      expect(exercise.reload.created_by_id).to eq(1)
      get exercises_path
      expect(response).to have_http_status(:ok)
    end

    it "needs a password and closes once someone is set up" do
      post setup_path, params: { user: { username: "mike", email: "m@example.com", password: "" } }
      expect(response).to have_http_status(:unprocessable_content)
      make_user(username: "x", admin: true)
      get new_setup_path
      expect(response).to redirect_to(root_path)
    end
  end

  describe "signing in" do
    before { admin }

    it "asks for a login first, then returns you to the page you wanted" do
      get routines_path
      expect(response).to redirect_to(new_session_path)
      post session_path, params: { login: "boss", password: "password123" }
      expect(response).to redirect_to(routines_url)
    end

    it "accepts the username or the email, in any case, and rejects a wrong password" do
      post session_path, params: { login: "BOSS@example.com", password: "password123" }
      expect(response).to redirect_to(root_url)
      delete session_path
      post session_path, params: { login: "boss", password: "nope" }
      expect(response).to have_http_status(:unprocessable_content)
      get routines_path
      expect(response).to redirect_to(new_session_path)
    end

    it "signs out" do
      sign_in(admin)
      delete session_path
      get routines_path
      expect(response).to redirect_to(new_session_path)
    end
  end

  describe "who can change what" do
    let!(:exercise) { Exercise.create!(name: "Squat") }

    it "lets any signed-in user view exercises, but only an admin change them" do
      sign_in(member)
      get exercises_path
      expect(response.body).to include("Squat")
      expect(response.body).not_to include("New exercise")
      post exercises_path, params: { exercise: { name: "Hack" } }
      patch exercise_path(exercise), params: { exercise: { name: "Hack" } }
      delete exercise_path(exercise)
      expect(response).to redirect_to(root_path)
      expect(exercise.reload.name).to eq("Squat")
      expect(Exercise.pluck(:name)).to eq(["Squat"])
      get edit_exercise_path(exercise)
      expect(response).to redirect_to(root_path)
    end

    it "lets an admin add and edit exercises and stamps who did it" do
      sign_in(admin)
      post exercises_path, params: { exercise: { name: "Bird Dog" } }
      made = Exercise.find_by!(name: "Bird Dog")
      expect(made.created_by).to eq(admin)
      sign_in(make_user(username: "second", admin: true))
      patch exercise_path(made), params: { exercise: { name: "Bird-Dog" } }
      expect(made.reload).to have_attributes(created_by: admin,
                                             updated_by: User.find_by(username: "second"))
    end

    it "lets any signed-in user manage routines, their schedule and workouts" do
      sign_in(member)
      post routines_path, params: { routine: { name: "Mine" } }
      routine = Routine.find_by!(name: "Mine")
      expect(routine.created_by).to eq(member)
      post routine_exercises_path, params: { routine_exercise: { routine_id: routine.id, exercise_id: exercise.id,
                                                                 day_of_week: "monday", sets: 2, reps: 8,
                                                                 rep_unit: "reps", order: 1 } }
      expect(RoutineExercise.count).to eq(1)
      patch routine_path(routine), params: { routine: { name: "Mine 2" } }
      expect(routine.reload.name).to eq("Mine 2")
      get workout_routine_path(routine)
      expect(response).to have_http_status(:found).or have_http_status(:ok)
    end

    it "keeps the user pages to admins" do
      sign_in(member)
      get admin_users_path
      expect(response).to redirect_to(root_path)
      post admin_users_path,
           params: { user: { username: "sneak", email: "s@example.com", password: "password123" } }
      expect(User.find_by(username: "sneak")).to be_nil
      patch admin_user_path(member), params: { user: { admin: "1" } }
      expect(member.reload).not_to be_admin
    end
  end

  describe "managing users" do
    before { sign_in(admin) }

    it "creates a user, who can sign in, and promotes them" do
      post admin_users_path, params: { user: { username: "sam", email: "sam@example.com",
                                               password: "password123", password_confirmation: "password123" } }
      sam = User.find_by!(username: "sam")
      expect(sam).not_to be_admin
      expect(sam.created_by).to eq(admin)
      patch admin_user_path(sam), params: { user: { admin: "1" } }
      expect(sam.reload).to be_admin
    end

    it "won't remove or delete the last admin, or delete yourself" do
      patch admin_user_path(admin), params: { user: { admin: "0" } }
      expect(admin.reload).to be_admin
      delete admin_user_path(admin)
      expect(User.exists?(admin.id)).to be(true)
      other = make_user(username: "other", admin: true)
      delete admin_user_path(other)
      expect(User.exists?(other.id)).to be(false)
    end
  end

  describe "your own account" do
    it "lets anyone change their own name, email and password" do
      sign_in(member)
      patch account_path, params: { user: { username: "patty", email: "patty@example.com",
                                            password: "newpassword1", password_confirmation: "newpassword1" } }
      expect(member.reload.username).to eq("patty")
      delete session_path
      post session_path, params: { login: "patty@example.com", password: "newpassword1" }
      expect(response).to redirect_to(root_url)
    end

    it "can't be used to make yourself an admin" do
      sign_in(member)
      patch account_path, params: { user: { username: "pat", admin: "1" } }
      expect(member.reload).not_to be_admin
    end
  end

  describe "password reset" do
    include ActiveJob::TestHelper

    it "emails a link that sets a new password, and ignores unknown emails" do
      member
      expect do
        perform_enqueued_jobs { post passwords_path, params: { email: "pat@example.com" } }
      end.to change { ActionMailer::Base.deliveries.size }.by(1)
      mail = ActionMailer::Base.deliveries.last
      token = mail.text_part.body.decoded[%r{/passwords/([^/\s]+)/edit}, 1]
      patch password_path(token),
            params: { password: "brandnew123", password_confirmation: "brandnew123" }
      expect(response).to redirect_to(new_session_path)
      post session_path, params: { login: "pat", password: "brandnew123" }
      expect(response).to redirect_to(root_url)
      expect { post passwords_path, params: { email: "nobody@example.com" } }
        .not_to(change { ActionMailer::Base.deliveries.size })
    end

    it "rejects a bad token" do
      member
      get edit_password_path("garbage")
      expect(response).to redirect_to(new_password_path)
    end
  end
end
