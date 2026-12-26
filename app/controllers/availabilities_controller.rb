class AvailabilitiesController < ApplicationController
  def update
    user = User.find(params[:user_id])
    authorize! :update, Availability.new(user: user)

    Availability.record(user: user, event: Event.find(params[:event_id]), status: params[:status])
    redirect_back_or_to user, status: :see_other
  end
end
