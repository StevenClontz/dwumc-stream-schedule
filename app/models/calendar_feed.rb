# iCalendar feed of the events a user is assigned to.
class CalendarFeed
  UID_DOMAIN = "dwumc-stream-schedule"
  # Calendar apps need a length for timed events, and we only store the start.
  TIMED_EVENT_DURATION = "PT1H"

  def initialize(user)
    @user = user
  end

  def filename
    "stream-schedule-#{@user.name.parameterize.presence || "calendar"}.ics"
  end

  def to_ical
    calendar = Icalendar::Calendar.new
    calendar.prodid = "-//#{UID_DOMAIN}//Stream Schedule//EN"
    calendar.publish
    calendar.append_custom_property("X-WR-CALNAME", "Stream Schedule – #{@user.name}")
    calendar.append_custom_property("X-PUBLISHED-TTL", "PT1H")
    events.each { |event| calendar.add_event(entry_for(event)) }
    calendar.to_ical
  end

  private

  def events
    @user.assigned_events.chronological.includes(:assigned_users)
  end

  def entry_for(event)
    Icalendar::Event.new.tap do |entry|
      entry.uid = "event-#{event.id}@#{UID_DOMAIN}"
      entry.summary = event.title
      entry.description = description_for(event)
      if event.all_day?
        entry.dtstart = Icalendar::Values::Date.new(event.starts_at.to_date)
      else
        entry.dtstart = Icalendar::Values::DateTime.new(event.starts_at.utc, "tzid" => "UTC")
        entry.duration = TIMED_EVENT_DURATION
      end
    end
  end

  def description_for(event)
    [ event.notes, "Serving: #{event.assigned_users.map(&:name).join(", ")}" ].compact.join("\n\n")
  end
end
