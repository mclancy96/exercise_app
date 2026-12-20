class User < ApplicationRecord
  include Auditable

  has_secure_password validations: false
  has_many :sessions, dependent: :destroy

  normalizes :email, with: ->(e) { e.strip.downcase }
  normalizes :username, with: lambda(&:strip)

  validates :username, presence: true, uniqueness: { case_sensitive: false }, length: { maximum: 40 },
                       format: { with: /\A[\w.-]+\z/, message: "can only use letters, numbers, . _ and -" }
  validates :email, presence: true, uniqueness: { case_sensitive: false },
                    format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :password, length: { minimum: 8, maximum: 72 }, allow_nil: true
  validates :password, presence: true, on: :create, unless: :password_digest?
  validates :password, confirmation: true
  validate :keep_an_admin, on: :update

  scope :alphabetical, -> { order(Arel.sql("LOWER(username)")) }
  scope :admins, -> { where(admin: true) }
  scope :claimed, -> { where.not(password_digest: nil) }

  # True until someone has finished first-run setup (user 1 exists without a password).
  def self.setup_required? = claimed.none?

  # Sign in with either the username or the email.
  def self.authenticate_by_login(login, password)
    login = login.to_s.strip
    return nil if login.blank?

    user = where("LOWER(username) = :l OR email = :l", l: login.downcase).first
    user if user&.password_digest? && user.authenticate(password)
  end

  # Rails 8.0 lets reset links last 15 minutes (newer versions expose this themselves).
  def password_reset_token_expires_in = 15.minutes

  def last_admin? = admin? && User.admins.where.not(id: id).none?

  private

  def keep_an_admin
    return unless admin_changed?(from: true, to: false) && User.admins.where.not(id: id).none?

    errors.add(:admin, "can't be removed from the last admin")
  end
end
