require 'test_helper'
require 'support_data'

class AccessControlTest < ActionDispatch::IntegrationTest
  include SupportData

  setup do
    create_base_data
    @user = create_user('user@example.com')
    @super = create_admin('super@example.com', 'super_administrator')
    @sub = create_admin('sub@example.com', 'sub_administrator')
  end

  test 'users cannot open or change the responses of others' do
    survey = Survey.create!(user_id: @user.id, title: 's', start_date: Date.current, end_date: Date.tomorrow)
    category = QuestionCategory.create!(survey_id: survey.id, title: 'c', enable: true)
    question = Question.create!(survey_id: survey.id, question_category_id: category.id, title: 'q', enable: true)
    answers = %w[a b].map { |title| Answer.create!(question_id: question.id, title: title, enable: true) }
    response = UsersQuestion.create!(user: @user, question: question, answer_ids: [answers[0].id])

    get edit_users_question_path(response)
    assert_redirected_to new_user_session_path
    log_in create_user('other@example.com')
    get edit_users_question_path(response)
    assert_response :not_found
    patch users_question_path(response), params: { users_question: { answer_ids: [answers[1].id] } }
    assert_response :not_found

    delete destroy_user_session_path
    log_in @user
    patch users_question_path(response), params: { users_question: { answer_ids: [answers[1].id] } }
    assert_redirected_to question_category_path(category)
    assert_equal [answers[1].id], response.reload.answer_ids
  end

  test 'question categories cannot be changed outside the admin area' do
    delete '/question_categories/1'
    assert_response :not_found
    post '/questions', params: { question: { title: 'x' } }
    assert_response :not_found
  end

  test 'super administrator manages operators' do
    log_in @super
    role = Role.find_by!(role: 'sub_administrator')
    assert_difference('Admin.count', 1) do
      post admin_operators_path, params: { operator: { email: @user.email, role_id: role.id, enable: '1' } }
    end
    operator = Operator.find(@user.reload.admin.id)
    assert_redirected_to admin_operator_path(operator)
    assert operator.role?(:sub_administrator)
    [admin_operators_path, admin_operator_path(operator), edit_admin_operator_path(operator)].each do |path|
      get path
      assert_response :success
      assert_includes @response.body, @user.email
    end

    reader = Role.create!(title: 'reader', role: 'reader')
    patch admin_operator_path(operator), params: { operator: { name: 'ignored', role_id: reader.id, enable: '0' } }
    operator = Operator.find(operator.id)
    assert_equal [@user.name, false, ['reader']], [operator.name, operator.enable, operator.roles.map(&:role)]

    # 없는 회원, 이미 운영자인 회원
    ['none@example.com', @user.email].each do |email|
      assert_no_difference('Admin.count') do
        post admin_operators_path, params: { operator: { email: email, role_id: role.id } }
      end
    end

    assert_equal @user.branch_id, operator.branch_id
    @user.update!(name: 'renamed')
    assert_equal 'renamed', Operator.find(operator.id).name

    assert_no_difference('User.count') { delete admin_operator_path(operator) }
    assert_nil User.find(@user.id).admin
  end

  test 'deleting a user also removes the admin role' do
    id = @sub.admin.id
    @sub.destroy!
    assert_not Admin.exists?(id)
    assert_not UserAdmin.exists?(admin_id: id)
    assert_not RoleAdmin.exists?(admin_id: id)
  end

  test 'super administrator cannot remove own access' do
    log_in @super
    get edit_admin_operator_path(@super.admin)
    assert_response :success
    assert_select 'form [type=submit]', 0
    id = @super.admin.id
    delete admin_operator_path(id)
    patch admin_operator_path(id), params: { operator: { name: 'me', enable: '0', role_id: Role.find_by!(role: 'sub_administrator').id } }
    admin = Admin.find(id)
    assert admin.enable
    assert admin.role?(:super_administrator)
  end

  test 'sub administrator cannot raise own privileges' do
    log_in @sub
    get admin_users_path
    assert_response :success
    get new_admin_operator_path
    assert_response :forbidden
    patch admin_user_path(@super), params: { user: { password: 'hacked1', password_confirmation: 'hacked1' } }
    assert_response :forbidden
    assert @super.reload.authenticate(PASSWORD)
    delete destroy_multiple_admin_users_path, params: { user_ids: [@user.id, @super.id] }
    assert_response :forbidden
    assert_equal 2, User.where(id: [@user.id, @super.id]).count
  end

  test 'disabled administrator loses admin access' do
    @super.admin.update!(enable: false)
    log_in @super
    get admin_path
    assert_response :forbidden
  end

  test 'admin creates and edits a user with family' do
    category = FamilyCategory.create!(title: 'f', enable: true)
    unused = FamilyCategory.create!(title: 'g', enable: true)
    log_in @super
    post admin_users_path, params: { user: {
      email: 'fam@example.com', name: 'fam', password: PASSWORD, password_confirmation: PASSWORD, birthday: '1990-01-01',
      sex: 'false', education_id: @education.id, live_type_id: @live_type.id,
      families_attributes: { '0' => { family_category_id: category.id, member: 2 }, '1' => { family_category_id: '', member: '' } }
    } }
    user = User.find_by!(email: 'fam@example.com')
    assert_redirected_to admin_user_path(user)
    assert_equal [2], user.families.map(&:member)
    assert_equal false, user.sex
    [admin_user_path(user), edit_admin_user_path(user), admin_users_path].each { |path| get path; assert_response :success }

    patch admin_user_path(user), params: { user: {
      name: 'fam2', families_attributes: { '0' => { id: user.families.first.id, family_category_id: '', member: 2 },
                                           '1' => { family_category_id: unused.id, member: 1 } }
    } }
    assert_redirected_to admin_user_path(user)
    assert_equal ['g'], User.find(user.id).families.map { |f| f.family_category.title }
    post export_excel_admin_users_path, params: { user_ids: [user.id] }
    assert_response :success
  end
end
