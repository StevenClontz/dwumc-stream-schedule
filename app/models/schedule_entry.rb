# Where one user stands for one event.
ScheduleEntry = Data.define(:user, :event, :availability, :assignment) do
  # "yes", "maybe", "no", or nil when they haven't answered
  def status = availability&.status

  def assigned? = assignment.present?

  # Assigned people first, then the most available.
  def sort_key
    [ assigned? ? 0 : 1, [ "yes", "maybe", nil, "no" ].index(status), user.name.downcase, user.id ]
  end
end
