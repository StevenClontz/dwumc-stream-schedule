require "test_helper"

class AvailabilityTest < ActiveSupport::TestCase
  setup { @pair = { user: users(:alex), event: events(:worship) } }

  test "record creates, replaces and clears an answer" do
    Availability.record(**@pair, status: "yes")
    Availability.record(**@pair, status: "no")
    assert_equal [ "no" ], Availability.where(@pair).pluck(:status)

    Availability.record(**@pair, status: "")
    assert_empty Availability.where(@pair)
  end

  test "rejects an unknown status, in the model and the database" do
    assert_raises(ActiveRecord::RecordInvalid) { Availability.record(**@pair, status: "perhaps") }

    Availability.record(**@pair, status: "yes")
    assert_raises(ActiveRecord::StatementInvalid) do
      Availability.connection.execute("UPDATE availabilities SET status = 'perhaps'")
    end
  end
end
