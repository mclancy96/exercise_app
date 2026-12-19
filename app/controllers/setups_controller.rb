# First run: claim user 1 (created by the users migration) as the admin account, so everything already in the
# app belongs to it.
class SetupsController < ApplicationController
  allow_unauthenticated_access
  skip_before_action :require_setup
  before_action { redirect_to root_path unless User.setup_required? }
  layout "auth"

  def new
    @user = User.new(admin: true)
  end

  def create
    @user = User.find_by(id: 1) || User.new(id: 1)
    @user.assign_attributes(params.expect(user: %i[username email password password_confirmation])
                                  .merge(admin: true))
    if params.dig(:user, :password).blank?
      @user.errors.add(:password, "can't be blank")
      render :new, status: :unprocessable_content
    elsif @user.save
      @user.update_columns(created_by_id: @user.id, updated_by_id: @user.id)
      start_new_session_for @user
      redirect_to root_path, notice: "Welcome, #{@user.username}! You're the admin."
    else
      render :new, status: :unprocessable_content
    end
  end
end
