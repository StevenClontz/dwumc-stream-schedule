# A person, who may be able to sign in. Volunteers can be scheduled, and admins manage
# everything. Someone can be either, both or neither.
class User < ApplicationRecord
  INVITATION_LIFETIME = 7.days

  devise :database_authenticatable, :recoverable, :rememberable, :validatable

  has_secure_token :calendar_token

  has_many :availabilities, dependent: :delete_all
  has_many :assignments, dependent: :delete_all
  has_many :assigned_events, through: :assignments, source: :event

  normalizes :name, with: ->(value) { value.squish }
  normalizes :email, with: ->(value) { value.strip.downcase.presence }
  normalizes :phone, :notes, with: ->(value) { value.strip.presence }

  validates :name, presence: true

  scope :volunteers, -> { where(volunteer: true) }
  scope :alphabetical, -> { order(arel_table[:name].lower, :id) }

  # Creates an admin, or promotes the existing user with this email.
  def self.create_admin!(email:, name: nil)
    user = find_or_initialize_by(email: email)
    user.name = name if name.present?
    user.admin = true
    user.save!
    user
  end

  def first_name = name.split.first

  # "Alex R.", for people who aren't signed in.
  def public_name
    first, *rest = name.split
    rest.empty? ? first : "#{first} #{rest.last.first}."
  end

  def password_set? = encrypted_password.present?

  # :no_email, :not_invited, :invited (link still valid) or :active
  def account_status
    if email.blank? then :no_email
    elsif password_set? then :active
    elsif reset_password_period_valid? then :invited
    else :not_invited
    end
  end

  # First-time invitations last longer than password resets.
  def password_link_lifetime
    password_set? ? self.class.reset_password_within : INVITATION_LIFETIME
  end

  def password_link_expires_at
    reset_password_sent_at && reset_password_sent_at + password_link_lifetime
  end

  # Overrides Devise, which has a single lifetime for every link.
  def reset_password_period_valid?
    password_link_expires_at.present? && password_link_expires_at.future?
  end

  # Replaces any earlier link. Returns the raw token; only its digest is stored.
  def generate_password_token! = set_reset_password_token

  # Emails an invitation, or a reset link to someone who already has a password.
  def send_password_link
    password_set? ? send_reset_password_instructions : send_invitation
  end

  def send_invitation
    UserMailer.invitation(self, generate_password_token!).deliver_now
  rescue StandardError
    # Nothing went out, so don't report this user as invited.
    update_columns(reset_password_token: nil, reset_password_sent_at: nil)
    raise
  end

  # The given events, in order, each with this user's availability and assignment.
  def schedule(events)
    events = events.to_a
    answers = availabilities.where(event: events).index_by(&:event_id)
    assigned = assignments.where(event: events).index_by(&:event_id)

    events.map do |event|
      ScheduleEntry.new(user: self, event: event, availability: answers[event.id], assignment: assigned[event.id])
    end
  end

  protected

  # Overrides Devise: people can be scheduled without an email or password.
  def email_required? = false

  def password_required? = !password.nil? || !password_confirmation.nil?
end
