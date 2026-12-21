# 내 정보 수정. 사용자 화면(users/edit)과 관리자 화면(admin/profile/edit)이 함께 쓴다.
module AccountUpdating
  extend ActiveSupport::Concern

  private

  # 정보를 바꾸려면 현재 비밀번호가 필요하다.
  def update_account(user)
    attributes = account_update_params
    current_password = attributes.delete(:current_password)
    attributes = attributes.except(:password, :password_confirmation) if attributes[:password].blank?
    return false unless update_with_password(user, current_password, attributes)

    # 비밀번호가 바뀌면 다른 기기의 로그인을 모두 끊는다.
    user.sessions.where.not(id: Current.session.id).destroy_all if attributes.key?(:password)
    true
  end

  def update_with_password(user, current_password, attributes)
    return user.update(attributes) if user.authenticate(current_password.to_s)

    user.assign_attributes(attributes)
    user.valid?
    user.errors.add(:current_password, current_password.blank? ? :blank : :invalid)
    false
  end

  def account_update_params
    params.require(:user).permit(:email, :password, :password_confirmation, :current_password,
                                 user_picture_attributes: [:id, :picture, :picture_cache, :_destroy])
  end
end
