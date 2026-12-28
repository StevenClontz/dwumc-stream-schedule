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

  test "the scheduler shows a month of events with people grouped by availability" do
    study = Event.create!(title: "Study", start_date: "2031-02-05", start_time: "18:30")
    Event.create!(title: "March study", start_date: "2031-03-05", start_time: "18:30")
    Availability.record(user: @alex, event: study, status: "no")
    Availability.record(user: users(:jordan), event: study, status: "yes")
    Assignment.create!(user: @alex, event: study)

    get scheduler_path(month: "2031-02")
    assert_select "h1", "February 2031"
    assert_select "h2", "Wed, Feb 5"
    assert_select "article", count: 1
    assert_select "article dt", count: 3
    assert_select "article dt:contains('Assigned') + dd", "Alex Rivera ×"
    assert_select "article dt:contains('Yes') + dd", "+ Jordan Lee"
    assert_select "article dt:contains('No answer') + dd", /Ada Admin.*Sam Patel/m
    assert_select "a[href=?]", scheduler_path(month: "2031-01")
    assert_select "a[href=?]", scheduler_path(month: "2031-03")
  end

  test "assigning from the scheduler returns to the same month" do
    month = scheduler_url(month: "2031-02")
    post user_event_assignment_path(@alex, @event), headers: { "Referer" => month }
    assert_redirected_to month
    delete user_event_assignment_path(@alex, @event), headers: { "Referer" => month }
    assert_redirected_to month
  end

  test "the scheduler falls back to this month" do
    [ nil, "", "2031-13", "junk", "2031-02-05", { "a" => "b" } ].each do |month|
      get scheduler_path(month: month)
      assert_select "h1", Date.current.strftime("%B %Y")
    end
  end

  test "the scheduler's query count doesn't depend on the number of events" do
    add_event = ->(day) {
      event = Event.create!(title: "Study", start_date: Date.new(2031, 2, day), all_day: true)
      Availability.record(user: @alex, event: event, status: "yes")
      Assignment.create!(user: @alex, event: event)
    }
    count_queries = -> {
      count = 0
      ActiveSupport::Notifications.subscribed(->(*) { count += 1 }, "sql.active_record") { get scheduler_path(month: "2031-02") }
      count
    }
    add_event.(1)
    count_queries.call
    before = count_queries.call
    (2..6).each(&add_event)
    assert_equal before, count_queries.call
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

  test "an admin who isn't a volunteer can still manage, but can't be scheduled" do
    Assignment.create!(user: @admin, event: @event)
    patch user_path(@admin), params: { user: { volunteer: "0" } }
    assert_not @admin.reload.volunteer?

    get user_path(@admin)
    assert_response :success
    assert_select "#not_volunteer li", /Sunday Worship/
    assert_select "#upcoming_events", count: 0
    assert_select "nav a", text: "My schedule", count: 0
    get users_path
    assert_select "li", /Ada Admin.*Not a volunteer/m
    get event_path(@event)
    assert_select "tr", /Ada Admin\s+Not a volunteer\s+Assigned/

    delete user_event_assignment_path(@admin, @event)
    post user_event_assignment_path(@admin, @event)
    assert_response :unprocessable_content
    assert_empty @admin.assignments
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

  test "creates a password link to pass on, for a new or active user" do
    [ users(:jordan), @alex ].each do |user|
      sign_in @admin
      get user_path(user)
      assert_select "form[action=?][data-turbo=false]", user_password_link_path(user)

      replaced, link = nil
      assert_no_emails { replaced, link = Array.new(2) { create_password_link(user) } }
      assert_equal "no-store", response.headers["Cache-Control"]
      sign_out :user

      set_password(replaced, "a new password")
      assert_response :unprocessable_content
      get link
      assert_response :success
      set_password(link, "a new password")
      assert user.reload.valid_password?("a new password")
      sign_out :user
    end
  end

  test "a password link needs an email address" do
    get user_path(users(:sam))
    assert_select "form[action=?]", user_password_link_path(users(:sam)), count: 0
    post user_password_link_path(users(:sam))
    assert_equal "Add an email address first.", flash[:alert]
    assert_nil users(:sam).reload.reset_password_token
  end

  test "an admin can't create a password link for themselves" do
    get user_path(@admin)
    assert_select "form[action=?]", user_password_link_path(@admin), count: 0
    post user_password_link_path(@admin)
    assert_redirected_to root_path
    assert_nil @admin.reload.reset_password_token
  end

  test "reports an email failure" do
    with_failing_email { post user_invitation_path(users(:jordan)) }
    assert_match "couldn't be sent", flash[:alert]
    assert_equal :not_invited, users(:jordan).reload.account_status
  end

  include ActionMailer::TestHelper

  private

  def create_password_link(user)
    post user_password_link_path(user)
    assert_response :success
    css_select("input[aria-label='Password link']").sole["value"]
  end

  def set_password(link, password)
    token = Rack::Utils.parse_query(URI(link).query)["reset_password_token"]
    put user_password_path, params: { user: { reset_password_token: token, password: password, password_confirmation: password } }
  end
end
