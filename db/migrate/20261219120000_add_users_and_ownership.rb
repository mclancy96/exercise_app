# Introduces users. Existing exercises, routines and workouts are assigned to user 1, which is created here as
# a placeholder admin without a password; the first visit to the app claims it.
#
# Only plain adds (no foreign-key changes), so SQLite never rebuilds the existing tables.
class AddUsersAndOwnership < ActiveRecord::Migration[8.0]
  AUDITED_TABLES = %i[exercises routines routine_exercises workouts].freeze

  def up
    create_table :users do |t|
      t.string :username, null: false
      t.string :email, null: false
      t.string :password_digest
      t.boolean :admin, null: false, default: false
      t.integer :created_by_id
      t.integer :updated_by_id
      t.timestamps
    end
    add_index :users, :username, unique: true
    add_index :users, :email, unique: true

    create_table :sessions do |t|
      t.references :user, null: false, foreign_key: true
      t.string :ip_address
      t.string :user_agent
      t.timestamps
    end

    now = connection.quote(Time.current)
    execute <<~SQL
      INSERT INTO users (id, username, email, admin, created_by_id, updated_by_id, created_at, updated_at)
      VALUES (1, 'admin', 'admin@localhost', 1, 1, 1, #{now}, #{now})
    SQL

    # Who created / last updated every record. Everything that exists today belongs to user 1.
    AUDITED_TABLES.each do |table|
      add_column table, :created_by_id, :integer
      add_column table, :updated_by_id, :integer
      add_index table, :created_by_id
      add_index table, :updated_by_id
      execute "UPDATE #{table} SET created_by_id = 1, updated_by_id = 1"
    end
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end
end
