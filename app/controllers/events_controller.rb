class EventsController < ApplicationController
  skip_before_action :authenticate_user!, only: :index
  load_and_authorize_resource

  def index
    @showing_past = params[:when] == "past"
    @events = @showing_past ? Event.past.reverse_chronological : Event.upcoming.chronological
    @events = @events.includes(:assigned_users)
  end

  def show
  end

  def new
  end

  def create
    if @event.save_with_repeats
      redirect_to @event.repeat_weekly ? events_path : @event, notice: "Event added."
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
  end

  def update
    if @event.update(event_params)
      redirect_to @event, notice: "Event saved."
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    @event.destroy!
    redirect_to events_path, notice: "Event deleted.", status: :see_other
  end

  private

  def event_params
    permitted = [ :title, :all_day, :start_date, :start_time, :notes ]
    permitted += [ :repeat_weekly, :repeat_until ] if action_name == "create"
    params.expect(event: permitted)
  end
end
