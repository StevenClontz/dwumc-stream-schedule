require "test_helper"

class VolunteerAccessTest < ActionDispatch::IntegrationTest
  setup do
    @alex = users(:alex)
    @jordan = users(:jordan)
    @event = events(:worship)
  end

  test "signed-out visitors are sent to sign in" do
    [ root_path, events_path, users_path, user_path(@alex), edit_account_path ].each do |path|
      get path
      assert_redirected_to new_user_session_path
    end
  end

  test "a volunteer sees their own page, without admin controls or notes" do
    sign_in @alex
    get root_path
    assert_redirected_to user_path(@alex)
    follow_redirect!
    assert_select "h1", /Alex Rivera/
    assert_select "td", /Sunday Worship/
    assert_no_match "Prefers mornings", response.body
    assert_select "a[href=?]", event_path(@event), count: 0
    assert_select "form[action=?]", user_event_assignment_path(@alex, @event), count: 0
  end

  test "a volunteer can't open other pages" do
    sign_in @alex
    [ user_path(@jordan), users_path, new_user_path, edit_user_path(@alex), events_path, event_path(@event), new_event_path ].each do |path|
      get path
      assert_redirected_to root_path, path
    end
  end

  test "a volunteer can't change anything but their own availability" do
    sign_in @alex
    assert_no_difference [ "User.count", "Event.count", "Assignment.count", "Availability.count" ] do
      patch user_event_availability_path(@jordan, @event), params: { status: "yes" }
      post user_event_assignment_path(@alex, @event)
      post events_path, params: { event: { title: "Mine", start_date: "2027-01-01", all_day: "1" } }
      delete event_path(@event)
      delete user_path(@jordan)
      post user_admin_access_path(@alex)
      post user_invitation_path(@jordan)
      patch user_path(@alex), params: { user: { name: "Changed", admin: "1" } }
      patch user_calendar_token_path(@jordan)
    end
    @alex.reload
    assert_not @alex.admin?
    assert_equal "Alex Rivera", @alex.name
    assert_equal "jordanToken", @jordan.reload.calendar_token

    patch user_event_availability_path(@alex, @event), params: { status: "maybe" }
    assert_redirected_to user_path(@alex)
    assert_equal "maybe", @alex.availabilities.sole.status

    patch user_event_availability_path(@alex, @event), params: { status: "" }
    assert_empty @alex.availabilities.reload
  end
end
