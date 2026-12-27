# 운영자: 기존 회원(User)에게 관리자(Admin) 권한과 역할을 준 것
class Operator < Admin
    attr_writer :email, :role_id

    validates :role_id, inclusion: { in: ->(_) { Role.where(enable: true).ids } }
    validate :user_must_be_assignable, on: :create

    before_validation :assign_user, on: :create
    after_save :replace_role

    def email
        defined?(@email) ? @email : user&.email
    end

    def role_id
        defined?(@role_id) ? @role_id.to_i : main_role&.id
    end

    private

    def assign_user
        found = User.find_by(email: email.to_s)
        build_user_admin(user: found) if found && found.user_admin.nil?
    end

    def user_must_be_assignable
        # 체험 회원이 관리자가 되면 '가입 없이 체험하기'를 쓸 수 없다.
        return errors.add(:email, :invalid) if user_admin&.user&.demo?
        return if user_admin

        errors.add(:email, User.exists?(email: email.to_s) ? :already_operator : :user_not_found)
    end

    def replace_role
        return unless defined?(@role_id)

        role_admins.where.not(role_id: role_id).destroy_all
        role_admins.find_or_create_by!(role_id: role_id)
        role_admins.reset
        roles.reset
    end
end
