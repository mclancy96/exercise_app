# frozen_string_literal: true

class ApplicationController < ActionController::Base
  include Authentication

  helper Playbook::PbKitHelper

  prepend_before_action :require_setup
  helper_method :current_user, :admin?

  private

  def current_user = Current.user
  def admin? = current_user&.admin?

  # Only an admin may change exercises and manage users.
  def require_admin
    redirect_to root_path, alert: "Only an admin can do that." unless admin?
  end

  # Until the first account is set up, everything goes to the setup screen.
  def require_setup
    redirect_to new_setup_path if User.setup_required?
  end
end
