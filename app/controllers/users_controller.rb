class UsersController < ApplicationController
  load_and_authorize_resource

  def index
    @users = User.alphabetical.includes(:assignments)
    @users = @users.volunteers unless can? :manage, User
  end

  def show
  end

  def new
  end

  def create
    if @user.save
      redirect_to @user, notice: "User added."
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
  end

  def update
    if @user.update(user_params)
      redirect_to @user, notice: "User saved."
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    @user.destroy!
    redirect_to users_path, notice: "Volunteer deleted.", status: :see_other
  end

  private

  # The admin flag is deliberately not here: see AdminAccessesController.
  def user_params
    params.expect(user: [ :name, :email, :phone, :notes, :volunteer ])
  end
end
