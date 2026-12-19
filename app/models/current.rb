class Current < ActiveSupport::CurrentAttributes
  attribute :session, :acting_user

  # The signed-in user, or the user a background job is acting for.
  def user = session&.user || acting_user
end
