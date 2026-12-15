class Users::RegistrationsController < ApplicationController
  before_action :redirect_if_authenticated, only: [:new, :create]
  before_action :require_authentication, only: [:edit, :update, :destroy]

  def new
    # 소셜 로그인에서 넘어온 경우가 아니면 남아 있던 연결 정보를 버린다.
    session.delete(:pending_oauth) unless params[:oauth]
    @user = User.new(session[:pending_oauth]&.slice('name', 'email'))
  end

  def create
    @user = User.new(sign_up_params)

    respond_to do |format|
      if @user.save
        oauth = session.delete(:pending_oauth)
        if oauth
          UserAuthentication.link!(@user, oauth['provider'], oauth['uid'])
          start_new_session_for @user
        end
        format.html { redirect_to oauth ? after_authentication_url : users_complete_path, notice: t('auth.registrations.signed_up') }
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

  # 정보를 바꾸려면 현재 비밀번호가 필요하다.
  def update
    @user = current_user
    attributes = account_update_params
    current_password = attributes.delete(:current_password)
    attributes = attributes.except(:password, :password_confirmation) if attributes[:password].blank?

    if update_with_password(current_password, attributes)
      # 비밀번호가 바뀌면 다른 기기의 로그인을 모두 끊는다.
      @user.sessions.where.not(id: Current.session.id).destroy_all if attributes.key?(:password)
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

  def update_with_password(current_password, attributes)
    return @user.update(attributes) if @user.authenticate(current_password.to_s)

    @user.assign_attributes(attributes)
    @user.valid?
    @user.errors.add(:current_password, current_password.blank? ? :blank : :invalid)
    false
  end

  def sign_up_params
    params.require(:user).permit(:name, :email, :password, :password_confirmation, :birthday, :sex,
                                 :job, :education_id, :live_type_id)
  end

  def account_update_params
    params.require(:user).permit(:email, :password, :password_confirmation, :current_password,
                                 user_picture_attributes: [:id, :picture, :picture_cache, :_destroy])
  end
end
