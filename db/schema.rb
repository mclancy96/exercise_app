# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_20_120000) do
  create_table "exercises", force: :cascade do |t|
    t.string "name"
    t.string "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "url"
    t.integer "created_by_id"
    t.integer "updated_by_id"
    t.index ["created_by_id"], name: "index_exercises_on_created_by_id"
    t.index ["updated_by_id"], name: "index_exercises_on_updated_by_id"
  end

  create_table "routine_exercises", force: :cascade do |t|
    t.integer "routine_id", null: false
    t.integer "exercise_id", null: false
    t.string "day_of_week"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "order", default: 0, null: false
    t.integer "sets"
    t.integer "reps"
    t.string "rep_unit"
    t.boolean "per_side", default: false, null: false
    t.integer "created_by_id"
    t.integer "updated_by_id"
    t.index ["created_by_id"], name: "index_routine_exercises_on_created_by_id"
    t.index ["exercise_id"], name: "index_routine_exercises_on_exercise_id"
    t.index ["routine_id", "exercise_id", "day_of_week"], name: "index_routine_ex_on_routine_exercise_day", unique: true
    t.index ["routine_id"], name: "index_routine_exercises_on_routine_id"
    t.index ["updated_by_id"], name: "index_routine_exercises_on_updated_by_id"
  end

  create_table "routines", force: :cascade do |t|
    t.string "name"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "created_by_id"
    t.integer "updated_by_id"
    t.index ["created_by_id"], name: "index_routines_on_created_by_id"
    t.index ["updated_by_id"], name: "index_routines_on_updated_by_id"
  end

  create_table "sessions", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "ip_address"
    t.string "user_agent"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "username", null: false
    t.string "email", null: false
    t.string "password_digest"
    t.boolean "admin", default: false, null: false
    t.integer "created_by_id"
    t.integer "updated_by_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "calendar_token"
    t.string "reminder_time"
    t.index ["calendar_token"], name: "index_users_on_calendar_token", unique: true
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["username"], name: "index_users_on_username", unique: true
  end

  create_table "workouts", force: :cascade do |t|
    t.integer "routine_id", null: false
    t.integer "day_of_week", default: 0, null: false
    t.datetime "start_time"
    t.datetime "end_time"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "created_by_id"
    t.integer "updated_by_id"
    t.integer "step", default: 1, null: false
    t.integer "idx", default: 0, null: false
    t.integer "steps_total"
    t.integer "steps_done", default: 0, null: false
    t.integer "exercise_count"
    t.integer "set_count"
    t.index ["created_by_id"], name: "index_workouts_on_created_by_id"
    t.index ["end_time"], name: "index_workouts_on_end_time"
    t.index ["routine_id"], name: "index_workouts_on_routine_id"
    t.index ["updated_by_id"], name: "index_workouts_on_updated_by_id"
  end

  add_foreign_key "routine_exercises", "exercises"
  add_foreign_key "routine_exercises", "routines"
  add_foreign_key "sessions", "users"
  add_foreign_key "workouts", "routines"
end
