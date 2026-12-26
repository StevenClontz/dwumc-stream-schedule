# Admins start at events, volunteers at their own schedule.
class HomeController < ApplicationController
  skip_authorization_check

  def show
    flash.keep
    redirect_to current_user.admin? ? events_path : user_path(current_user)
  end
end
