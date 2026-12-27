# A user is serving at an event.
class Assignment < ApplicationRecord
  belongs_to :user
  belongs_to :event

  validates :event_id, uniqueness: { scope: :user_id }
  validate :user_is_a_volunteer, on: :create

  private

  def user_is_a_volunteer
    errors.add(:user, "isn't a volunteer") if user && !user.volunteer?
  end
end
