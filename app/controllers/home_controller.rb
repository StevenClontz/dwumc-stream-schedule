# Volunteers start at their own schedule, everyone else at the events list.
class HomeController < ApplicationController
  skip_before_action :authenticate_user!, only: :show
  skip_authorization_check

  def show
    flash.keep
    volunteer = user_signed_in? && current_user.volunteer? && !current_user.admin?
    redirect_to(volunteer ? user_path(current_user) : events_path)
  end

  # An address that works for everyone, for sharing.
  def my_schedule
    flash.keep
    redirect_to user_path(current_user)
  end
end
