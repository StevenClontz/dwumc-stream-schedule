# One month of events with everyone's availability, for admins to assign people.
class SchedulersController < ApplicationController
  def show
    authorize! :manage, Assignment

    @month = requested_month || Date.current.beginning_of_month
    @events = Event.in_month(@month).chronological.includes(:availabilities, :assignments)
    @users = User.all.to_a
  end

  private

  # From "YYYY-MM", or nil if that isn't a month.
  def requested_month
    Date.strptime(params[:month].to_s[/\A\d{4}-\d{2}\z/].to_s, "%Y-%m")
  rescue Date::Error
    nil
  end
end
