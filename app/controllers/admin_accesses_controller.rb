class AdminAccessesController < ApplicationController
  before_action :load_user

  def create
    @user.update!(admin: true)
    redirect_to @user, notice: "#{@user.name} is now an admin."
  end

  def destroy
    @user.update!(admin: false)
    redirect_to @user, notice: "#{@user.name} is no longer an admin.", status: :see_other
  end

  private

  def load_user
    @user = User.find(params[:user_id])
    authorize! :change_admin_access, @user
  end
end
