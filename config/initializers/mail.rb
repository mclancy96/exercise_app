# Password-reset email.
#
# Set SMTP_ADDRESS (and usually SMTP_PORT, SMTP_USERNAME, SMTP_PASSWORD, MAIL_FROM) to send real email,
# e.g. through Gmail with an app password. Without it, emails are written to the log instead
# (`docker logs exercise_app`), and an admin can always reset a password from Admin → Users.
class LogDelivery
  def initialize(_settings = {}); end

  def deliver!(mail)
    body = (mail.text_part || mail).body.decoded
    Rails.logger.warn("[mail] SMTP not configured; email to #{Array(mail.to).join(', ')} — #{mail.subject}\n#{body}")
  end
end

ActiveSupport.on_load(:action_mailer) do
  ActionMailer::Base.add_delivery_method :log, LogDelivery
end

Rails.application.configure do
  next if Rails.env.test?

  if ENV["SMTP_ADDRESS"].present?
    config.action_mailer.delivery_method = :smtp
    config.action_mailer.smtp_settings = {
      address: ENV["SMTP_ADDRESS"],
      port: ENV.fetch("SMTP_PORT", 587).to_i,
      user_name: ENV["SMTP_USERNAME"].presence,
      password: ENV["SMTP_PASSWORD"].presence,
      authentication: ENV["SMTP_USERNAME"].present? ? :plain : nil,
      enable_starttls_auto: ENV.fetch("SMTP_STARTTLS", "true") == "true"
    }.compact
  else
    config.action_mailer.delivery_method = :log
  end
  config.action_mailer.raise_delivery_errors = true
end
