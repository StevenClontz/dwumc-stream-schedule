# Replaces a user's private calendar link, which disables the old one.
class CalendarTokensController < ApplicationController
  def update
    user = User.find(params[:user_id])
    authorize! :reset_calendar_token, user

    user.regenerate_calendar_token
    redirect_to user, notice: "New calendar link created. Subscribe again with the new link."
  end
end
