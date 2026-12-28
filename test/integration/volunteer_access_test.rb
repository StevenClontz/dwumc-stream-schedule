require "test_helper"

class VolunteerAccessTest < ActionDispatch::IntegrationTest
  setup do
    @alex = users(:alex)
    @jordan = users(:jordan)
    @event = events(:worship)
  end

  test "signed-out visitors see the schedule with shortened names and nothing private" do
    @event.update!(notes: "Door code 1234")
    Assignment.create!(user: @alex, event: @event)

    get root_path
    assert_redirected_to events_path
    follow_redirect!
    assert_select "li", /Sunday Worship.*Alex R\./m
    assert_select "h2", @event.starts_at.strftime("%B %Y")
    assert_select "h3", @event.starts_at.strftime("%a, %b %-d")
    assert_select "a[href=?]", scheduler_path, count: 0
    [ "Rivera", "alex@example.com", "555-0101", "Prefers mornings", "Door code" ].each { |text| assert_no_match text, response.body }
    assert_select "a[href=?]", new_event_path, count: 0
    assert_select "a[href=?]", event_path(@event), count: 0

    get events_path(when: "past")
    assert_select "li", /Last Week/
  end

  test "signed-out visitors are sent to sign in for everything else" do
    [ event_path(@event), new_event_path, edit_event_path(@event), users_path, user_path(@alex), edit_account_path, scheduler_path ].each do |path|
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

  test "a volunteer's events are grouped by month and date, with past and distant ones collapsed" do
    distant = Event.create!(title: "Distant", start_date: 3.months.from_now.to_date, all_day: true)
    sign_in @alex
    get user_path(@alex)

    assert_select "#upcoming_events" do
      assert_select "th", @event.starts_at.strftime("%B %Y")
      assert_select "th", @event.starts_at.strftime("%a, %b %-d")
      assert_select "td", /Sunday Worship\s+10:30 AM/
      assert_select "td", text: /Last Week|Distant/, count: 0
    end
    assert_select "details[open]", count: 0
    assert_select "details#past_events td", /Last Week/
    assert_select "details#later_events td", /Distant/

    Event.where(id: [ distant, events(:last_week) ]).destroy_all
    get user_path(@alex)
    assert_select "details", count: 0

    Event.destroy_all
    get user_path(@alex)
    assert_select "#upcoming_events", /No events in the next two months/
  end

  test "a volunteer sees names and contact details on both lists, without admin controls" do
    @event.update!(notes: "Door code 1234")
    Assignment.create!(user: @alex, event: @event)
    sign_in @jordan

    [ events_path, users_path ].each do |path|
      get path
      assert_response :success
      assert_select "li", /Alex Rivera/
      assert_select "a[href=?]", "mailto:alex@example.com"
      assert_select "a[href=?]", "tel:555-0101"
      [ "Prefers mornings", "Door code", "No sign-in" ].each { |text| assert_no_match text, response.body }
      [ new_event_path, event_path(@event), new_user_path, user_path(@alex), scheduler_path ].each do |link|
        assert_select "a[href=?]", link, count: 0
      end
    end
  end

  test "someone who isn't a volunteer starts at the events list and is hidden from volunteers" do
    @alex.update!(volunteer: false)
    sign_in @alex
    get root_path
    assert_redirected_to events_path
    get user_path(@alex)
    assert_select "#not_volunteer", /You're not a volunteer/

    sign_in @jordan
    get users_path
    assert_select "li", text: /Alex Rivera/, count: 0
    assert_select "li", /Jordan Lee/
  end

  test "myschedule goes to your own schedule, signing in first if needed" do
    get "/myschedule"
    assert_redirected_to new_user_session_path
    post user_session_path, params: { user: { email: "alex@example.com", password: "correct horse" } }
    assert_redirected_to "/myschedule"
    follow_redirect!
    assert_redirected_to user_path(@alex)
    follow_redirect!
    assert_select "nav a[href='/myschedule'][aria-current=page]", "My schedule"
  end

  test "a volunteer can't open other pages" do
    sign_in @alex
    [ user_path(@jordan), new_user_path, edit_user_path(@alex), event_path(@event), new_event_path, scheduler_path ].each do |path|
      get path
      assert_redirected_to root_path, path
    end
  end

  test "only admins can create password links" do
    post user_password_link_path(@jordan)
    assert_redirected_to new_user_session_path

    sign_in @alex
    [ @jordan, @alex ].each do |user|
      post user_password_link_path(user)
      assert_redirected_to root_path
      assert_nil user.reload.reset_password_token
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
