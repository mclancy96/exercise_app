class PasswordsController < ApplicationController
  allow_unauthenticated_access
  before_action :set_user_by_token, only: %i[edit update]
  rate_limit to: 10, within: 3.minutes, only: :create,
             with: -> { redirect_to new_password_path, alert: "Try again later." }
  layout "auth"

  def new; end

  def create
    if (user = User.claimed.find_by(email: params[:email].to_s.strip.downcase))
      PasswordsMailer.reset(user, base_url: request.base_url).deliver_later
    end
    redirect_to new_session_path,
                notice: "If that email has an account, a reset link is on its way."
  end

  def edit; end

  def update
    if params[:password].blank?
      flash.now[:alert] = "Enter a new password."
      render :edit, status: :unprocessable_content
    elsif @user.update(params.permit(:password, :password_confirmation))
      @user.sessions.destroy_all
      redirect_to new_session_path, notice: "Password changed. Sign in with your new password."
    else
      flash.now[:alert] = @user.errors.full_messages.to_sentence
      render :edit, status: :unprocessable_content
    end
  end

  private

  def set_user_by_token
    @user = User.find_by_password_reset_token!(params[:token])
  rescue ActiveSupport::MessageVerifier::InvalidSignature, ActiveRecord::RecordNotFound
    redirect_to new_password_path, alert: "That reset link is invalid or has expired."
  end
end
