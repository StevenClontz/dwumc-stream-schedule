require "test_helper"

class UserTest < ActiveSupport::TestCase
  include ActionMailer::TestHelper

  test "needs only a name, and gets a calendar token" do
    user = User.create!(name: "  Pat   Doe ", email: " ")
    assert_equal "Pat Doe", user.name
    assert_nil user.email
    assert_predicate user.calendar_token, :present?
    assert_not User.new.valid?
  end

  test "public name hides the surname" do
    names = [ "Alex Rivera", "Mary Ann van Dyke", "Cher" ]
    assert_equal [ "Alex R.", "Mary D.", "Cher" ], names.map { |name| User.new(name: name).public_name }
  end

  test "many users can have no email, but emails are unique ignoring case" do
    assert User.new(name: "Another", email: "").valid?
    assert_not User.new(name: "Another", email: " ALEX@example.com ").valid?
  end

  test "passwords are at least 10 characters" do
    assert_not users(:alex).update(password: "short")
    assert users(:alex).update(password: "long enough")
  end

  test "someone without a password can't sign in with a blank one" do
    assert_not users(:jordan).valid_password?("")
  end

  test "account status" do
    assert_equal :no_email, users(:sam).account_status
    assert_equal :active, users(:alex).account_status
    assert_equal :not_invited, users(:jordan).account_status

    users(:jordan).generate_password_token!
    assert_equal :invited, users(:jordan).account_status
    travel 7.days + 1.minute
    assert_equal :not_invited, users(:jordan).account_status
  end

  test "invitations last 7 days and resets 6 hours" do
    invited, active = users(:jordan), users(:alex)
    [ invited, active ].each(&:generate_password_token!)

    travel 5.hours
    assert active.reset_password_period_valid?
    travel 2.hours
    assert_not active.reset_password_period_valid?
    assert invited.reset_password_period_valid?
    travel 7.days
    assert_not invited.reset_password_period_valid?
  end

  test "sends an invitation or a reset depending on whether there is a password" do
    assert_emails(2) do
      users(:jordan).send_password_link
      users(:alex).send_password_link
    end
    invitation, reset = ActionMailer::Base.deliveries.last(2)
    assert_match "invited", invitation.subject
    assert_match "Reset", reset.subject
    assert_match "6 hours", reset.text_part.body.to_s
  end

  test "the invitation only mentions serving to volunteers" do
    bodies = [ true, false ].map do |volunteer|
      users(:jordan).update!(volunteer: volunteer)
      users(:jordan).send_invitation
      mail = ActionMailer::Base.deliveries.last
      [ mail.text_part.body.to_s, mail.html_part.body.to_s ]
    end
    bodies.first.each { |body| assert_match "as a volunteer", body }
    bodies.last.each { |body| assert_no_match(/volunteer|serving|assignments/, body) }
  end

  test "a failed invitation doesn't count as invited" do
    with_failing_email do
      assert_raises(Postmark::Error) { users(:jordan).send_invitation }
    end
    assert_equal :not_invited, users(:jordan).reload.account_status
  end

  test "create_admin! creates or promotes" do
    created = User.create_admin!(email: "New@Example.com", name: "New Admin")
    assert_predicate created, :admin?
    assert_equal "new@example.com", created.email

    promoted = User.create_admin!(email: "ALEX@example.com")
    assert_equal users(:alex), promoted
    assert_predicate promoted, :admin?
    assert_raises(ActiveRecord::RecordInvalid) { User.create_admin!(email: "nameless@example.com") }
  end

  test "schedule lists the given events with answers and assignments" do
    Availability.record(user: users(:alex), event: events(:worship), status: "maybe")
    Assignment.create!(user: users(:alex), event: events(:cleanup))

    schedule = users(:alex).schedule(Event.upcoming.chronological)
    assert_equal [ events(:worship), events(:cleanup) ], schedule.map(&:event)
    assert_equal [ "maybe", nil ], schedule.map(&:status)
    assert_equal [ false, true ], schedule.map(&:assigned?)
  end

  test "deleting a user removes their answers and assignments" do
    Availability.record(user: users(:alex), event: events(:worship), status: "yes")
    Assignment.create!(user: users(:alex), event: events(:worship))
    assert_difference [ "Availability.count", "Assignment.count" ], -1 do
      users(:alex).destroy!
    end
  end
end
