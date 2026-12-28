class Ability
  include CanCan::Ability

  def initialize(user)
    # The schedule is public. Views decide how much to say about the people on it.
    can :index, Event

    return unless user

    if user.admin?
      can :manage, :all
      # Admins can't lock themselves out, so there is always at least one.
      # They change their own password from their account, which asks for the current one.
      cannot [ :destroy, :change_admin_access, :create_password_link ], User, id: user.id
    else
      can :index, User
      can [ :show, :reset_calendar_token ], User, id: user.id
      can :update, Availability, user_id: user.id
    end
  end
end
