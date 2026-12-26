module ApplicationHelper
  STATUS_STYLES = {
    "yes" => "bg-green-100 text-green-800 ring-green-600/20",
    "maybe" => "bg-amber-100 text-amber-800 ring-amber-600/20",
    "no" => "bg-red-100 text-red-800 ring-red-600/20",
    nil => "bg-gray-100 text-gray-600 ring-gray-500/20"
  }.freeze

  def status_button_classes(status, active:)
    active ? STATUS_STYLES.fetch(status) : "bg-white text-gray-500 ring-gray-300 hover:bg-gray-50"
  end

  def nav_link_to(label, path, active: request.path.start_with?(path))
    link_to label, path, class: [ "text-sm", active ? "font-medium text-indigo-600" : "text-gray-600 hover:text-gray-900" ],
                         aria: { current: ("page" if active) }
  end

  def account_status_text(user)
    case user.account_status
    when :no_email then "No email yet. Add one so they can sign in."
    when :not_invited then "Not invited yet."
    when :invited then "Invited. The link expires #{user.password_link_expires_at.strftime("%b %-d")}."
    when :active then "Active."
    end
  end

  def password_link_label(user)
    { not_invited: "Send invitation", invited: "Send a new invitation", active: "Send password reset" }[user.account_status]
  end
end
