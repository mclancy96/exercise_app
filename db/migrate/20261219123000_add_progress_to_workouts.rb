# A workout now remembers where you are in it (so you can resume) and a snapshot of what was
# planned, so history stays accurate if the routine is edited later. Plain add_column only.
class AddProgressToWorkouts < ActiveRecord::Migration[8.1]
  def change
    add_column :workouts, :step, :integer, default: 1, null: false
    add_column :workouts, :idx, :integer, default: 0, null: false
    add_column :workouts, :steps_total, :integer
    add_column :workouts, :steps_done, :integer, default: 0, null: false
    add_column :workouts, :exercise_count, :integer
    add_column :workouts, :set_count, :integer
    add_index :workouts, :end_time
  end
end
