require "test_helper"

class CalendarFeedTest < ActiveSupport::TestCase
  test "lists assigned events, timed and all-day" do
    alex, jordan = users(:alex), users(:jordan)
    timed = Event.create!(title: "Worship; early, loud", notes: "Bring cables", start_date: "2027-01-03", start_time: "10:30")
    all_day = Event.create!(title: "Retreat", start_date: "2027-01-04", all_day: true)
    [ [ alex, timed ], [ jordan, timed ], [ alex, all_day ] ].each { |user, event| Assignment.create!(user:, event:) }

    ical = CalendarFeed.new(alex).to_ical
    unfolded = ical.gsub("\r\n ", "")
    assert_includes unfolded, "UID:event-#{timed.id}@dwumc-stream-schedule\r\n"
    assert_includes unfolded, "DTSTART:20270103T163000Z\r\n"
    assert_includes unfolded, "DURATION:PT1H\r\n"
    assert_includes unfolded, "DTSTART;VALUE=DATE:20270104\r\n"
    assert_equal 1, unfolded.scan("DURATION:").size, "all-day events have no duration"
    assert_includes unfolded, 'SUMMARY:Worship\; early\, loud'
    assert_includes unfolded, 'Bring cables\n\nServing: Alex Rivera\, Jordan Lee'

    parsed = Icalendar::Calendar.parse(ical).first
    assert_equal [ "Worship; early, loud", "Retreat" ], parsed.events.map { |event| event.summary.to_s }
  end

  test "is empty without assignments" do
    assert_not_includes CalendarFeed.new(users(:sam)).to_ical, "VEVENT"
  end
end
