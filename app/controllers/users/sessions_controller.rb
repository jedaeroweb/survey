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
      redirect_to new_user_session_path, alert: t('auth.sessions.invalid')
    else
      start_new_session_for user
      redirect_to after_authentication_url, status: :see_other
    end
  end

  def destroy
    terminate_session
    redirect_to new_user_session_path, notice: t('auth.sessions.signed_out'), status: :see_other
  end
end
