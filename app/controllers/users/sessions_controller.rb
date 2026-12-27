class Users::SessionsController < ApplicationController
  before_action :redirect_if_authenticated, only: [:new, :create]
  rate_limit to: 10, within: 3.minutes, only: :create,
             with: -> { redirect_to new_user_session_path, alert: t('auth.sessions.rate_limited') }

  def new
    @user = User.new
  end

  def create
    credentials = params.expect(user: [:email, :password])
    user = User.authenticate_by(email: credentials[:email].to_s, password: credentials[:password].to_s)

    if user.nil?
      # 이메일을 다시 입력하지 않도록 폼을 그대로 보여준다
      @user = User.new(email: credentials[:email].to_s)
      flash.now[:alert] = t('auth.sessions.invalid')
      render :new, status: :unprocessable_entity
    else
      start_new_session_for user
      redirect_to demo_admin_param ? admin_path : after_authentication_url, status: :see_other
    end
  end

  def destroy
    terminate_session
    redirect_to new_user_session_path, notice: t('auth.sessions.signed_out'), status: :see_other
  end

  private

  # 데모의 '관리자 화면 체험하기'로 연 로그인 화면이면 'admin'
  def demo_admin_param
    'admin' if DemoHelper.demo? && params[:demo] == 'admin'
  end
end
