# Devise 시절의 비밀번호 해시는 "비밀번호 + pepper"로 만들어져 있다.
# 그런 해시로 로그인에 성공하면 pepper 없는 해시로 바꿔 저장한다.
# 모든 사용자의 해시가 바뀐 뒤에는 이 concern을 지워도 된다.
module LegacyPepperPassword
  extend ActiveSupport::Concern

  LEGACY_PEPPER = 'sleepinglion'.freeze

  def authenticate_password(unencrypted_password)
    super || authenticate_legacy_password(unencrypted_password)
  end

  def authenticate(unencrypted_password)
    authenticate_password(unencrypted_password)
  end

  private

  def authenticate_legacy_password(unencrypted_password)
    return false if unencrypted_password.blank? || password_digest_was.blank?
    return false unless BCrypt::Password.new(password_digest_was).is_password?("#{unencrypted_password}#{LEGACY_PEPPER}")

    update_columns(password_digest: BCrypt::Password.create(unencrypted_password))
    self
  end
end
