# Something to staff. Only the start is stored. All-day events start at local midnight on
# their date, so timed and all-day events sort and filter on the same column.
class Event < ApplicationRecord
  MAX_OCCURRENCES = 208 # about four years of weekly events
  TIME_FORMAT = /\A([01]\d|2[0-3]):[0-5]\d(:[0-5]\d)?\z/

  has_many :availabilities, dependent: :delete_all
  has_many :assignments, dependent: :delete_all
  has_many :assigned_users, -> { alphabetical }, through: :assignments, source: :user

  # Not stored: see save_with_repeats.
  attribute :repeat_weekly, :boolean, default: false
  attribute :repeat_until, :date

  normalizes :title, with: ->(value) { value.squish }
  normalizes :notes, with: ->(value) { value.strip.presence }

  before_validation :apply_start
  after_save :forget_start_input

  validates :title, :start_date, presence: true
  validates :start_time, presence: true, unless: :all_day?
  validate :repeat_until_makes_sense, if: :repeat_weekly

  scope :upcoming, -> { where(starts_at: Time.current.beginning_of_day..) }
  scope :soon, -> { upcoming.where(starts_at: ..soon_cutoff) }
  scope :later, -> { where.not(starts_at: ..soon_cutoff) }
  scope :past, -> { where(starts_at: ...Time.current.beginning_of_day) }
  scope :in_month, ->(date) { where(starts_at: date.in_time_zone.all_month) }
  scope :chronological, -> { order(:starts_at, all_day: :desc, id: :asc) }
  scope :reverse_chronological, -> { order(starts_at: :desc, all_day: :asc, id: :desc) }

  # The last moment that counts as soon.
  def self.soon_cutoff = 2.months.from_now.end_of_day

  # start_date and start_time are how forms edit starts_at.
  def start_date
    defined?(@start_date) ? @start_date : starts_at&.to_date
  end

  def start_date=(value)
    @start_date = ActiveModel::Type::Date.new.cast(value)
  end

  # "HH:MM", or nil when there is no time to show.
  def start_time
    return @start_time if defined?(@start_time)

    # Midnight on a stored all-day event is a placeholder, not a time someone chose.
    starts_at&.strftime("%H:%M") unless all_day_in_database && !starts_at_changed?
  end

  def start_time=(value)
    @start_time = value.to_s[TIME_FORMAT]
  end

  def starts_label
    day = starts_at.strftime("%a, %b %-d, %Y")
    all_day? ? day : "#{day}, #{time_label}"
  end

  def time_label = all_day? ? "All day" : starts_at.strftime("%-l:%M %p")

  # Saves this event and, if repeat_weekly is set, a separate event for each following week
  # through repeat_until. Returns false, saving nothing, when invalid.
  def save_with_repeats
    return save unless repeat_weekly
    return false unless valid?

    later_starts = occurrence_starts.drop(1)
    transaction do
      save!
      later_starts.each { |start| self.class.create!(title:, notes:, all_day:, starts_at: start) }
    end
    true
  end

  # The volunteers among the given users, each with their availability and assignment for this
  # event. Anyone assigned before they stopped volunteering is still included.
  def roster(users = User.all)
    answers = availabilities.index_by(&:user_id)
    assigned = assignments.index_by(&:user_id)

    users.select { |user| user.volunteer? || assigned.key?(user.id) }.map { |user|
      ScheduleEntry.new(user: user, event: self, availability: answers[user.id], assignment: assigned[user.id])
    }.sort_by(&:sort_key)
  end

  def reload(...)
    forget_start_input
    super
  end

  private

  def apply_start
    return if start_date.nil?

    if all_day?
      self.starts_at = start_date.in_time_zone
    elsif start_time
      self.starts_at = Time.zone.parse("#{start_date.iso8601} #{start_time}")
    end
  end

  def forget_start_input
    remove_instance_variable(:@start_date) if defined?(@start_date)
    remove_instance_variable(:@start_time) if defined?(@start_time)
  end

  # Adding weeks to a zoned time keeps the local time across daylight saving changes.
  # Stops one past the limit, which is enough to tell that it was exceeded.
  def occurrence_starts
    (0..MAX_OCCURRENCES).lazy
      .map { |week| starts_at + week.weeks }
      .take_while { |start| start.to_date <= repeat_until }
      .to_a
  end

  def repeat_until_makes_sense
    if repeat_until.nil?
      errors.add(:repeat_until, :blank)
    elsif start_date && repeat_until < start_date
      errors.add(:repeat_until, "must be on or after the first event")
    elsif starts_at && occurrence_starts.size > MAX_OCCURRENCES
      errors.add(:repeat_until, "would create more than #{MAX_OCCURRENCES} events")
    end
  end
end
