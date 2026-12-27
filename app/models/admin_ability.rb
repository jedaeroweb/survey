class AdminAbility
    include CanCan::Ability

    def initialize(admin)
        # 화면에서는 can?(:delete, ...)를 쓰므로 :destroy 규칙을 함께 따르게 한다.
        alias_action :delete, to: :destroy

        return unless admin

        can :read, AdminHome

        if admin.role?(:super_administrator) || admin.role?(:administrator)
            can :manage, :all
        elsif admin.role?(:sub_administrator) || admin.role?(:operator)
            can :manage, :all
            cannot [:create, :update, :destroy], Operator
            protect_admin_accounts
        elsif admin.role?(:exporter)
            can :manage, User
            protect_admin_accounts
        elsif admin.role?(:sub_operator) || admin.role?(:reader)
            can :read, :all
            cannot :read, Operator
        end

        protect_demo_accounts
    end

    private

    # 비밀번호가 공개된 체험 계정은 최고관리자도 바꾸거나 지울 수 없다 (DEMO=true).
    def protect_demo_accounts
        cannot([:update, :destroy], User) { |user| user.demo? }
        cannot([:update, :destroy], Operator) { |operator| operator.user&.demo? }
    end

    # 관리자 계정의 비밀번호를 바꿔 더 높은 권한을 얻는 것을 막는다.
    def protect_admin_accounts
        cannot [:update, :destroy], User do |user|
            user.admin.present?
        end
    end
end
