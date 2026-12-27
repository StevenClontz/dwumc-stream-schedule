# A user's answer for an event. No record means they haven't answered.
class Availability < ApplicationRecord
  STATUSES = %w[yes maybe no].freeze

  belongs_to :user
  belongs_to :event

  enum :status, STATUSES.index_by(&:itself), validate: true, scopes: false, instance_methods: false

  validates :event_id, uniqueness: { scope: :user_id }
  validate :user_is_a_volunteer, on: :create

  # Saves the answer, replacing any earlier one. A blank status clears it.
  def self.record(user:, event:, status:)
    return where(user: user, event: event).delete_all if status.blank?

    find_or_initialize_by(user: user, event: event).update!(status: status)
  end

  private

  def user_is_a_volunteer
    errors.add(:user, "isn't a volunteer") if user && !user.volunteer?
  end
end
