class Ability
  include CanCan::Ability

  def initialize(user)
    return unless user

    if user.admin?
      can :manage, :all
      # Admins can't lock themselves out, so there is always at least one.
      cannot [ :destroy, :change_admin_access ], User, id: user.id
    else
      can [ :show, :reset_calendar_token ], User, id: user.id
      can :update, Availability, user_id: user.id
    end
  end
end
