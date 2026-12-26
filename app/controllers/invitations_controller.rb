# Emails a volunteer a link to set their password.
class InvitationsController < ApplicationController
  def create
    user = User.find(params[:user_id])
    authorize! :invite, user

    if user.email.blank?
      redirect_to user, alert: "Add an email address first."
    else
      user.send_password_link
      redirect_to user, notice: "Email sent to #{user.email}."
    end
  end
end
