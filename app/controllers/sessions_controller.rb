class SessionsController < ApplicationController
  allow_unauthenticated_access only: %i[new create]
  rate_limit to: 10, within: 3.minutes, only: :create,
             with: lambda {
               redirect_to new_session_path, alert: "Too many attempts. Try again in a few minutes."
             }
  layout "auth"

  def new
    redirect_to root_path if authenticated?
  end

  def create
    if (user = User.authenticate_by_login(params[:login], params[:password]))
      start_new_session_for user
      redirect_to after_authentication_url
    else
      flash.now[:alert] = "That username/email and password don't match."
      @login = params[:login]
      render :new, status: :unprocessable_content
    end
  end

  def destroy
    terminate_session
    redirect_to new_session_path, status: :see_other
  end
end
