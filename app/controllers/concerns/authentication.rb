# Rails 8 기본 인증(bin/rails generate authentication)을 바탕으로 한다.
# 이 앱은 접근 제어를 CanCan으로 하므로 로그인을 전역으로 강제하지 않고,
# 필요한 컨트롤러에서 before_action :require_authentication 을 쓴다.
module Authentication
  extend ActiveSupport::Concern

  included do
    helper_method :current_user, :user_signed_in?
  end

  private

  def current_user
    resume_session&.user
  end

  def user_signed_in?
    resume_session.present?
  end

  def require_authentication
    return if resume_session

    session[:return_to_after_authenticating] = request.fullpath if request.get?
    redirect_to new_user_session_path, alert: t(:login_first)
  end

  def redirect_if_authenticated
    redirect_to root_path if user_signed_in?
  end

  def resume_session
    Current.session ||= find_session_by_cookie
  end

  def find_session_by_cookie
    Session.find_by(id: cookies.signed[:session_id]) if cookies.signed[:session_id]
  end

  def after_authentication_url
    session.delete(:return_to_after_authenticating) || root_path
  end

  def start_new_session_for(user)
    user.sessions.create!(user_agent: request.user_agent, ip_address: request.remote_ip).tap do |new_session|
      Current.session = new_session
      cookies.signed.permanent[:session_id] = { value: new_session.id, httponly: true, same_site: :lax }
    end
  end

  def terminate_session
    resume_session&.destroy
    Current.session = nil
    cookies.delete(:session_id)
  end
end
