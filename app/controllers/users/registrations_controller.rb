class Users::RegistrationsController < ApplicationController
  include AccountUpdating

  before_action :redirect_if_authenticated, only: [:new, :create]
  before_action :require_authentication, only: [:edit, :update, :destroy]
  before_action :protect_demo_user, only: [:edit, :update, :destroy]

  def new
    @user = User.new
  end

  def create
    @user = User.new(sign_up_params)

    respond_to do |format|
      if @user.save
        format.html { redirect_to users_complete_path, notice: t('auth.registrations.signed_up') }
        format.json { render json: @user, status: :created }
      else
        format.html { render :new, status: :unprocessable_entity }
        format.json { render json: @user.errors, status: :unprocessable_entity }
      end
    end
  end

  def edit
    @user = current_user
  end

  def update
    @user = current_user

    if update_account(@user)
      redirect_to root_path, notice: t('auth.registrations.updated'), status: :see_other
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    user = current_user
    terminate_session
    user.destroy
    redirect_to root_path, notice: t('auth.registrations.destroyed'), status: :see_other
  end

  private

  # 여러 사람이 함께 쓰는 체험 계정은 수정하거나 탈퇴할 수 없다
  def protect_demo_user
    redirect_to root_path, alert: t('demo.protected') if current_user.demo?
  end

  def sign_up_params
    params.require(:user).permit(:name, :email, :password, :password_confirmation, :birthday, :sex,
                                 :job, :education_id, :live_type_id, user_picture_attributes: [:picture])
  end
end
