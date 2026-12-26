class AssignmentsController < ApplicationController
  authorize_resource
  before_action :load_user_and_event

  def create
    assignments.first_or_create!
    redirect_back_or_to @event, status: :see_other
  end

  def destroy
    assignments.delete_all
    redirect_back_or_to @event, status: :see_other
  end

  private

  def load_user_and_event
    @user = User.find(params[:user_id])
    @event = Event.find(params[:event_id])
  end

  def assignments = Assignment.where(user: @user, event: @event)
end
