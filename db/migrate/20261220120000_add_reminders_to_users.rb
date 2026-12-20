# Workout reminders are a calendar subscription: a private link per user, and the time of day to be reminded.
# Plain add_column / add_index only.
class AddRemindersToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :calendar_token, :string
    add_column :users, :reminder_time, :string
    add_index :users, :calendar_token, unique: true
  end
end
