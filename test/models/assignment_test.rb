require "test_helper"

class AssignmentTest < ActiveSupport::TestCase
  test "a user is assigned to an event at most once" do
    first = Assignment.create!(user: users(:alex), event: events(:worship))
    assert_not first.dup.valid?
    assert_raises(ActiveRecord::RecordNotUnique) { first.dup.save!(validate: false) }
  end

  test "only volunteers can be assigned or give availability, but existing records stay valid" do
    alex, event = users(:alex), events(:worship)
    assignment = Assignment.create!(user: alex, event: event)
    alex.update!(volunteer: false)
    assert assignment.reload.valid?
    assert_not Assignment.new(user: alex, event: events(:cleanup)).valid?
    assert_raises(ActiveRecord::RecordInvalid) { Availability.record(user: alex, event: event, status: "yes") }
  end
end
