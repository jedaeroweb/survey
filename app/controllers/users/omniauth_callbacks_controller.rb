class Users::OmniauthCallbacksController < ApplicationController
  # Apple은 콜백을 외부 사이트에서 POST로 보낸다. 위조 방지는 OmniAuth의 state 검사가 맡는다.
  skip_forgery_protection only: :create

  def create
    auth = request.env['omniauth.auth']
    return failure if auth.blank? || auth.uid.blank?

    authentication = UserAuthentication.find_for(auth.provider, auth.uid)

    if user_signed_in?
      link_to_current_user(auth, authentication)
    elsif authentication
      start_new_session_for authentication.user
      redirect_to after_authentication_url
    elsif auth.info.email.present? && User.exists?(email: auth.info.email)
      # 이메일만 같다고 자동으로 연결하면 계정을 빼앗길 수 있으므로 직접 로그인한 뒤 연결하게 한다.
      redirect_to new_user_session_path, alert: t('auth.oauth.email_taken')
    else
      # 생년월일 등 필수 정보가 더 필요하므로 가입 화면에서 마저 입력받는다.
      session[:pending_oauth] = { 'provider' => auth.provider.to_s, 'uid' => auth.uid.to_s,
                                  'name' => auth.info.name.to_s.first(60), 'email' => auth.info.email.to_s.first(60) }
      redirect_to new_user_registration_path(oauth: 1), notice: t('auth.oauth.complete_profile')
    end
  end

  def failure
    redirect_to new_user_session_path, alert: t('auth.oauth.failure')
  end

  private

  def link_to_current_user(auth, authentication)
    if authentication && authentication.user_id != current_user.id
      redirect_to profile_edit_path, alert: t('auth.oauth.linked_to_other')
    else
      UserAuthentication.link!(current_user, auth.provider, auth.uid) unless authentication
      redirect_to profile_edit_path, notice: t('auth.oauth.linked')
    end
  end

  # 관리자 화면에서 연결을 시작했으면 관리자 화면으로 돌아간다.
  def profile_edit_path
    from_admin = request.env['omniauth.origin'].to_s.include?(admin_profile_path(locale: nil))
    from_admin ? edit_admin_profile_path : edit_user_registration_path
  end
end
