require "test_helper"

class AssignmentTest < ActiveSupport::TestCase
  test "a user is assigned to an event at most once" do
    first = Assignment.create!(user: users(:alex), event: events(:worship))
    assert_not first.dup.valid?
    assert_raises(ActiveRecord::RecordNotUnique) { first.dup.save!(validate: false) }
  end
end
