# The reminder feed a calendar app subscribes to. Calendar apps can't sign in, so the secret in the link is the key.
class CalendarsController < ApplicationController
  allow_unauthenticated_access

  def show
    user = User.find_by(calendar_token: params[:token])
    return head :not_found unless user

    response.headers["Cache-Control"] = "no-cache"
    render plain: CalendarFeed.new(user, url: root_url).to_ics, content_type: "text/calendar; charset=utf-8"
  end
end
