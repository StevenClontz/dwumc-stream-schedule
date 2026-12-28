# Shows an admin a link for setting someone's password, to pass on without email.
class PasswordLinksController < ApplicationController
  # Renders instead of redirecting, so the token is never stored. It can't be shown again.
  def create
    @user = User.find(params[:user_id])
    authorize! :create_password_link, @user

    if @user.email.blank?
      redirect_to @user, alert: "Add an email address first."
    else
      no_store
      @url = edit_user_password_url(reset_password_token: @user.generate_password_token!)
    end
  end
end
