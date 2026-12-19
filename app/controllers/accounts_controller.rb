# Everyone's own settings: username, email and password.
class AccountsController < ApplicationController
  def show
    @user = current_user
  end

  def update
    @user = current_user
    attrs = params.expect(user: %i[username email password password_confirmation])
    attrs = attrs.except(:password, :password_confirmation) if attrs[:password].blank?
    if @user.update(attrs)
      redirect_to account_path, notice: "Saved."
    else
      render :show, status: :unprocessable_content
    end
  end
end
