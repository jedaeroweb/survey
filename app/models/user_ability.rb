class UserAbility
    include CanCan::Ability
    def initialize(user)
        cannot :manage, :all
        if user
            can :read, [Home,Question,Survey]
            can :upvote, Survey, public_display: true
            can :manage, UsersQuestion, user_id: user.id
        end
    end
end
