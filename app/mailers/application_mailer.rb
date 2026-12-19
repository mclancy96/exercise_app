class ApplicationMailer < ActionMailer::Base
  default from: -> { ENV.fetch("MAIL_FROM", "Exercise App <exercise@localhost>") }
  layout "mailer"
end
