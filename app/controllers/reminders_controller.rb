# Turn the workout reminders on or off, choose the time, or replace the private link.
class RemindersController < ApplicationController
  def update
    time = params[:enabled] == "1" ? params[:time].presence || "07:00" : nil
    if current_user.update(reminder_time: time)
      current_user.calendar_token!
      redirect_to account_path(anchor: "reminders"), notice: time ? "Reminders on." : "Reminders off.",
                                                     status: :see_other
    else
      redirect_to account_path(anchor: "reminders"), alert: current_user.errors.full_messages.to_sentence
    end
  end

  def reset
    current_user.reset_calendar_token!
    redirect_to account_path(anchor: "reminders"), status: :see_other,
                                                   notice: "New link made. Add it to your calendar again."
  end
end
