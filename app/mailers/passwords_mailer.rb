class PasswordsMailer < ApplicationMailer
  # base_url comes from the request, so links work with whatever address you use for the NAS.
  def reset(user, base_url:)
    @user = user
    @url = "#{base_url}#{Rails.application.routes.url_helpers.edit_password_path(user.password_reset_token)}"
    mail subject: "Reset your Exercise App password", to: user.email
  end
end
