require "test_helper"

class AdminTest < ActionDispatch::IntegrationTest
  setup do
    @admin = users(:admin)
    @alex = users(:alex)
    @event = events(:worship)
    sign_in @admin
  end

  test "every admin page renders" do
    Assignment.create!(user: @alex, event: @event)
    get root_path
    assert_redirected_to events_path
    [ events_path, events_path(when: "past"), new_event_path, event_path(@event), edit_event_path(@event), edit_event_path(events(:cleanup)),
      users_path, new_user_path, edit_user_path(@alex), user_path(@admin), *User.all.map { |user| user_path(user) } ].each do |path|
      get path
      assert_response :success, path
    end
  end

  test "the lists have full names, contact details and admin controls" do
    Assignment.create!(user: @alex, event: @event)
    get events_path
    assert_select "li", /Alex Rivera/
    assert_select "a[href=?]", "tel:555-0101"
    assert_select "a[href=?]", event_path(@event)
    assert_select "a[href=?]", new_event_path
    get users_path
    assert_select "a[href=?]", user_path(@alex)
    assert_select "li", /Sam Patel\s+No sign-in/
  end

  test "creates timed, all-day and repeating events" do
    post events_path, params: { event: { title: "Study", all_day: "0", start_date: "2027-01-06", start_time: "18:30", repeat_weekly: "0", repeat_until: "" } }
    assert_redirected_to Event.last
    post events_path, params: { event: { title: "Retreat", all_day: "1", start_date: "2027-01-06", start_time: "", repeat_weekly: "0" } }
    assert_predicate Event.last, :all_day?

    assert_difference "Event.count", 3 do
      post events_path, params: { event: { title: "Weekly", all_day: "0", start_date: "2027-01-06", start_time: "18:30", repeat_weekly: "1", repeat_until: "2027-01-20" } }
    end
    assert_redirected_to events_path
  end

  test "shows errors for an invalid event and keeps what was typed" do
    post events_path, params: { event: { title: "Study", start_date: "2027-01-06", start_time: "" } }
    assert_response :unprocessable_content
    assert_select "[role=alert] li", "Start time can't be blank"
    assert_select "input[type=date][value=?]", "2027-01-06"
  end

  test "updates and deletes events" do
    patch event_path(@event), params: { event: { start_time: "09:00" } }
    assert_equal "09:00", @event.reload.start_time
    delete event_path(@event)
    assert_not Event.exists?(@event.id)
  end

  test "assigns and unassigns, tolerating repeats" do
    2.times { post user_event_assignment_path(@alex, @event) }
    assert_equal [ @alex ], @event.assigned_users.to_a
    2.times { delete user_event_assignment_path(@alex, @event) }
    assert_empty @event.assigned_users.reload
  end

  test "sets a volunteer's availability and rejects an unknown status" do
    patch user_event_availability_path(@alex, @event), params: { status: "yes" }
    assert_equal "yes", @alex.availabilities.sole.status
    patch user_event_availability_path(@alex, @event), params: { status: "perhaps" }
    assert_response :unprocessable_content
  end

  test "adds a volunteer, but only the admin-access action grants admin" do
    post users_path, params: { user: { name: "Pat Doe", email: "", admin: "1" } }
    pat = User.find_by!(name: "Pat Doe")
    assert_not pat.admin?

    post user_admin_access_path(pat)
    assert_predicate pat.reload, :admin?
    delete user_admin_access_path(pat)
    assert_not pat.reload.admin?
  end

  test "an admin can't delete or demote themselves" do
    delete user_path(@admin)
    delete user_admin_access_path(@admin)
    assert_predicate @admin.reload, :admin?
  end

  test "inviting needs an email address" do
    assert_no_emails { post user_invitation_path(users(:sam)) }
    assert_equal "Add an email address first.", flash[:alert]
  end

  test "reports an email failure" do
    with_failing_email { post user_invitation_path(users(:jordan)) }
    assert_match "couldn't be sent", flash[:alert]
    assert_equal :not_invited, users(:jordan).reload.account_status
  end

  include ActionMailer::TestHelper
end
