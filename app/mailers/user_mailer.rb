class UserMailer < ApplicationMailer
  def invitation(user, token)
    @user = user
    @token = token
    mail to: user.email, subject: "You're invited to the DWUMC livestream schedule"
  end
end
