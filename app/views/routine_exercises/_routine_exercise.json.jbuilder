json.extract! routine_exercise, :id, :routine_id, :exercise_id, :day_of_week, :created_at,
              :updated_at
json.url routine_exercise_url(routine_exercise, format: :json)
