# Public: calendar apps can't sign in, so the token in the URL is the credential.
class CalendarsController < ActionController::Base
  def show
    feed = CalendarFeed.new(User.find_by!(calendar_token: params[:token]))

    expires_in 5.minutes
    send_data feed.to_ical, type: "text/calendar; charset=utf-8", filename: feed.filename,
                            disposition: params.key?(:download) ? "attachment" : "inline"
  end
end
