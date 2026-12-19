module Admin
  class UsersController < ApplicationController
    before_action :require_admin
    before_action :set_user, only: %i[edit update destroy]

    def index
      @users = User.claimed.alphabetical
    end

    def new
      @user = User.new
    end

    def create
      @user = User.new(user_params)
      if user_params[:password].present? && @user.save
        redirect_to admin_users_path, notice: "#{@user.username} can now sign in."
      else
        @user.errors.add(:password, "can't be blank") if user_params[:password].blank?
        render :new, status: :unprocessable_content
      end
    end

    def edit; end

    def update
      attrs = user_params
      attrs = attrs.except(:password, :password_confirmation) if attrs[:password].blank?
      if @user.update(attrs)
        @user.sessions.destroy_all if attrs[:password].present? && @user != current_user
        redirect_to admin_users_path, notice: "#{@user.username} updated."
      else
        render :edit, status: :unprocessable_content
      end
    end

    def destroy
      if @user == current_user
        redirect_to admin_users_path, alert: "You can't delete your own account."
      elsif @user.last_admin?
        redirect_to admin_users_path, alert: "You can't delete the last admin."
      else
        @user.destroy!
        redirect_to admin_users_path, notice: "#{@user.username} deleted."
      end
    end

    private

    def set_user
      @user = User.find(params[:id])
    end

    def user_params
      params.expect(user: %i[username email admin password password_confirmation])
    end
  end
end
