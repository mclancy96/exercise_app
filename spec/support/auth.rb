module AuthHelpers
  def make_user(username: "pat", admin: false, password: "password123")
    User.create!(username: username, email: "#{username}@example.com", password: password,
                 password_confirmation: password, admin: admin)
  end

  def sign_in(user, password: "password123")
    post session_path, params: { login: user.username, password: password }
  end
end

RSpec.configure do |config|
  config.include AuthHelpers
  config.before { Current.reset }
  config.after { Current.reset }
end
