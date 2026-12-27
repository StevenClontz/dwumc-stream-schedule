require "test_helper"

class EventTest < ActiveSupport::TestCase
  test "a timed event needs a date and a time" do
    event = Event.new(title: "Study")
    assert_not event.valid?
    assert_equal [ :start_date, :start_time ], event.errors.attribute_names

    event.assign_attributes(start_date: "2027-01-06", start_time: "18:30")
    assert event.save
    assert_equal Time.zone.local(2027, 1, 6, 18, 30), event.reload.starts_at
    assert_equal "Wed, Jan 6, 2027, 6:30 PM", event.starts_label
  end

  test "an all-day event needs only a date and ignores the time" do
    event = Event.create!(title: "Retreat", start_date: "2027-01-06", start_time: "18:30", all_day: true)
    assert_equal Time.zone.local(2027, 1, 6), event.starts_at
    assert_nil event.start_time
    assert_equal "Wed, Jan 6, 2027", event.starts_label
  end

  test "malformed dates and times are rejected" do
    assert_not Event.new(title: "Bad", start_date: "2027-02-31", start_time: "10:00").valid?
    assert_not Event.new(title: "Bad", start_date: "2027-01-06", start_time: "25:00").valid?
  end

  test "clearing the date or time of a saved event is an error, not ignored" do
    assert_not events(:worship).update(start_date: "")
    assert_not events(:worship).reload.update(start_time: "")
  end

  test "starts_at can be set directly" do
    event = events(:worship)
    event.update!(start_time: "09:00")
    event.update!(starts_at: Time.zone.local(2027, 3, 1, 8, 15))
    assert_equal Time.zone.local(2027, 3, 1, 8, 15), event.reload.starts_at
  end

  test "switching between timed and all-day" do
    event = events(:worship)
    date = event.start_date
    event.update!(all_day: true)
    assert_equal date.in_time_zone, event.reload.starts_at

    assert_not event.update(all_day: false), "should ask for a time rather than assume midnight"
    assert_equal [ :start_time ], event.errors.attribute_names
    assert event.update(all_day: false, start_time: "09:15")
    assert_equal "09:15", event.reload.start_time
    assert_equal date, event.start_date
  end

  test "all-day events come first within a day" do
    day = 20.days.from_now.to_date
    timed = Event.create!(title: "Midnight vigil", start_date: day, start_time: "00:00")
    all_day = Event.create!(title: "Retreat", start_date: day, all_day: true)
    assert_equal [ all_day, timed ], Event.chronological.last(2)
  end

  test "events today are upcoming all day long" do
    travel_to Time.zone.local(2027, 1, 6, 23, 0) do
      all_day = Event.create!(title: "Retreat", start_date: Date.current, all_day: true)
      morning = Event.create!(title: "Breakfast", start_date: Date.current, start_time: "08:00")
      yesterday = Event.create!(title: "Yesterday", start_date: Date.yesterday, all_day: true)
      assert_includes Event.upcoming, all_day
      assert_includes Event.upcoming, morning
      assert_includes Event.past, yesterday
      assert_not_includes Event.upcoming, yesterday
    end
  end

  test "soon runs from today through the same day two months later" do
    travel_to Time.zone.local(2027, 1, 6, 12, 0) do
      yesterday, today, last_soon, first_later = %w[2027-01-05 2027-01-06 2027-03-06 2027-03-07].map do |date|
        Event.create!(title: date, start_date: date, start_time: date == "2027-03-06" ? "23:30" : "00:00")
      end
      created = Event.where(id: [ yesterday, today, last_soon, first_later ])
      assert_equal [ today, last_soon ], created.soon.chronological
      assert_equal [ first_later ], created.later
      assert_equal [ yesterday ], created.past
    end
  end

  test "in_month uses local month boundaries" do
    first, last, before, after = [ [ 2027, 1, 1 ], [ 2027, 1, 31, 23, 59 ], [ 2026, 12, 31, 23, 59 ], [ 2027, 2, 1 ] ].map do |parts|
      Event.create!(title: "Edge", starts_at: Time.zone.local(*parts))
    end
    in_january = Event.where(title: "Edge").in_month(Date.new(2027, 1, 1)).chronological
    assert_equal [ first, last ], in_january
    assert_not_includes in_january, before
    assert_not_includes in_january, after
  end

  test "time label" do
    assert_equal "10:30 AM", events(:worship).time_label
    assert_equal "All day", events(:cleanup).time_label
  end

  test "weekly repeats keep the local time across daylight saving" do
    event = Event.new(title: "Worship", notes: "Bring cables", start_date: "2027-03-07", start_time: "10:30",
                      repeat_weekly: true, repeat_until: "2027-03-21")
    assert_difference("Event.count", 3) { assert event.save_with_repeats }

    created = Event.where(title: "Worship").chronological
    assert_equal %w[2027-03-07 2027-03-14 2027-03-21], created.map { |e| e.start_date.iso8601 }
    assert_equal [ "10:30" ], created.map(&:start_time).uniq
    assert_equal [ -6, -5, -5 ], created.map { |e| e.starts_at.utc_offset / 3600 }
    assert_equal [ "Bring cables" ], created.map(&:notes).uniq
  end

  test "all-day events can repeat" do
    event = Event.new(title: "Prep", start_date: "2027-03-08", all_day: true, repeat_weekly: true, repeat_until: "2027-03-20")
    assert_difference("Event.count", 2) { assert event.save_with_repeats }
    assert Event.where(title: "Prep").all?(&:all_day?)
  end

  test "repeat end date is required, not before the start, and limited" do
    event = Event.new(title: "Worship", start_date: "2027-01-03", start_time: "10:30", repeat_weekly: true)
    last_allowed = Date.new(2027, 1, 3) + 207.weeks

    assert_no_difference "Event.count" do
      [ nil, "2027-01-02", last_allowed + 1.week ].each do |date|
        event.repeat_until = date
        assert_not event.save_with_repeats
        assert_equal [ :repeat_until ], event.errors.attribute_names
      end
    end

    event.repeat_until = last_allowed
    assert_difference("Event.count", 208) { assert event.save_with_repeats }
  end

  test "roster leaves out non-volunteers unless they are already assigned" do
    Assignment.create!(user: users(:alex), event: events(:worship))
    [ users(:admin), users(:alex) ].each { |user| user.update!(volunteer: false) }
    assert_equal [ users(:alex), users(:jordan), users(:sam) ], events(:worship).roster.map(&:user)
    assert_equal [ users(:jordan), users(:sam) ], events(:cleanup).roster.map(&:user)
  end

  test "roster puts assigned people first, then the most available" do
    event = events(:worship)
    pat = User.create!(name: "Pat Doe")
    Availability.record(user: users(:sam), event: event, status: "no")
    Assignment.create!(user: users(:sam), event: event)
    Availability.record(user: users(:admin), event: event, status: "no")
    Availability.record(user: users(:alex), event: event, status: "maybe")
    Availability.record(user: users(:jordan), event: event, status: "yes")

    assert_equal [ users(:sam), users(:jordan), users(:alex), pat, users(:admin) ], event.roster.map(&:user)
    assert_equal [ "no", "yes", "maybe", nil, "no" ], event.roster.map(&:status)
  end
end
