# Lets people change their own password.
class AccountsController < ApplicationController
  skip_authorization_check # only ever touches current_user

  def edit
    @user = current_user
  end

  def update
    @user = User.find(current_user.id)

    # Devise treats a blank new password as "leave it unchanged" and reports success.
    if password_params[:password].blank?
      @user.errors.add(:password, :blank)
      render :edit, status: :unprocessable_content
    elsif @user.update_with_password(password_params)
      bypass_sign_in @user # the new password ends every other session
      redirect_to root_path, notice: "Password changed. Other devices were signed out."
    else
      render :edit, status: :unprocessable_content
    end
  end

  private

  def password_params
    params.expect(user: [ :current_password, :password, :password_confirmation ])
  end
end
