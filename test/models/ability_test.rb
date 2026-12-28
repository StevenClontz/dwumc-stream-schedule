require "test_helper"

class AbilityTest < ActiveSupport::TestCase
  test "admins manage everything except their own admin access and account" do
    ability = Ability.new(users(:admin))
    [ Event, Assignment, User, Availability ].each { |model| assert ability.can?(:manage, model) }
    assert ability.can?(:destroy, users(:alex))
    assert ability.can?(:change_admin_access, users(:alex))
    assert ability.can?(:create_password_link, users(:alex))
    assert ability.can?(:update, users(:admin))
    assert ability.cannot?(:create_password_link, users(:admin))
    assert ability.cannot?(:destroy, users(:admin))
    assert ability.cannot?(:change_admin_access, users(:admin))
  end

  test "volunteers see events and contacts, and manage only their own availability and calendar link" do
    alex, jordan = users(:alex), users(:jordan)
    ability = Ability.new(alex)
    assert ability.can?(:index, Event)
    assert ability.can?(:index, User)
    assert ability.can?(:show, alex)
    assert ability.can?(:reset_calendar_token, alex)
    assert ability.can?(:update, Availability.new(user: alex))

    assert ability.cannot?(:update, Availability.new(user: jordan))
    [ :show, :reset_calendar_token, :create_password_link ].each { |action| assert ability.cannot?(action, jordan) }
    [ :update, :destroy, :invite, :create_password_link, :change_admin_access ].each { |action| assert ability.cannot?(action, alex) }
    [ :show, :create, :update, :destroy ].each { |action| assert ability.cannot?(action, Event) }
    assert ability.cannot?(:create, Assignment)
  end

  test "signed-out visitors can only list events" do
    ability = Ability.new(nil)
    assert ability.can?(:index, Event)
    [ :show, :create, :update, :destroy ].each { |action| assert ability.cannot?(action, Event) }
    [ :index, :show ].each { |action| assert ability.cannot?(action, User) }
  end
end
