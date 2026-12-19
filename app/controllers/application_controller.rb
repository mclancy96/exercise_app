# frozen_string_literal: true

class ApplicationController < ActionController::Base
  helper Playbook::PbKitHelper
  before_action :set_date

  def home; end

  private

  def set_date
    @date = Time.zone.today.strftime("%A")
  end
end
