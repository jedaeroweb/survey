# 여러 통합 테스트가 함께 쓰는 데이터
module SupportData
  PASSWORD = 'a12345'.freeze

  def create_base_data
    @branch = Branch.create!(company_id: Company.create!(title: 'c').id, title: 'b')
    @education = Education.create!(title: 'e', enable: true)
    @live_type = LiveType.create!(title: 'l', enable: true)
  end

  def create_user(email, **attributes)
    User.create!({ name: 'user', email: email, birthday: '1981-06-02', sex: true, password: PASSWORD,
                   education: @education, live_type: @live_type }.merge(attributes))
  end

  def create_admin(email, role)
    user = create_user(email)
    admin = Admin.create!(branch_id: @branch.id, name: role)
    UserAdmin.create!(user: user, admin: admin)
    RoleAdmin.create!(admin: admin, role: Role.find_or_create_by!(title: role, role: role))
    user
  end

  def log_in(user)
    post user_session_path, params: { user: { email: user.email, password: PASSWORD } }
  end
end
