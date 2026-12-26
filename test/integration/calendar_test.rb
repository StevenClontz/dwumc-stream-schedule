require "test_helper"

class CalendarTest < ActionDispatch::IntegrationTest
  test "the feed works signed out, until the link is reset" do
    alex = users(:alex)
    Assignment.create!(user: alex, event: events(:worship))

    get calendar_path("alexToken")
    assert_response :success
    assert_equal "text/calendar; charset=utf-8", response.content_type
    assert_match "SUMMARY:Sunday Worship", response.body
    get calendar_path("alexToken", download: true)
    assert_match(/\Aattachment; filename="stream-schedule-alex-rivera.ics"/, response.headers["content-disposition"])

    sign_in alex
    patch user_calendar_token_path(alex)
    get calendar_path("alexToken")
    assert_response :not_found
    get calendar_path(alex.reload.calendar_token)
    assert_response :success
  end
end
