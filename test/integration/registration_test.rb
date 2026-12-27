require 'test_helper'
require 'support_data'

class RegistrationTest < ActionDispatch::IntegrationTest
  include SupportData

  setup do
    create_base_data
    OmniAuth.config.test_mode = true
  end

  teardown do
    OmniAuth.config.test_mode = false
    OmniAuth.config.mock_auth.clear
  end

  test 'visitor signs up and logs in' do
    get new_user_registration_path
    assert_response :success
    assert_difference('User.count', 1) { sign_up }
    assert_redirected_to users_complete_path
    follow_redirect!
    assert_response :success

    log_in User.find_by!(email: 'new@example.com')
    assert_redirected_to root_path
  end

  test 'sign up with missing data shows errors' do
    assert_no_difference('User.count') { sign_up(email: '', password: '', password_confirmation: '') }
    assert_response :unprocessable_entity
  end

  test 'respondent information is optional' do
    assert_difference('User.count', 1) { sign_up(birthday: '', sex: nil, education_id: '', live_type_id: '') }
    user = User.find_by!(email: 'new@example.com')
    assert_equal [nil] * 4, user.attributes.values_at('birthday', 'sex', 'education_id', 'live_type_id')
    assert_no_difference('User.count') { sign_up(email: 'x@example.com', password_confirmation: 'different') }
  end

  test 'new social account signs up right away and can log in again' do
    assert_difference(['User.count', 'UserAuthentication.count'], 1) { callback 'github', '1', 'New@example.com' }
    assert_redirected_to root_path
    user = User.last
    assert_equal ['social', 'new@example.com', nil], [user.name, user.email, user.password_digest]

    delete destroy_user_session_path
    # 비밀번호가 없는 회원은 이메일로 로그인할 수 없다
    ['', PASSWORD].each { |password| assert_no_difference('Session.count') { post user_session_path, params: { user: { email: user.email, password: password } } } }
    assert_no_difference('User.count') { callback 'github', '1', 'new@example.com' }
    assert_redirected_to root_path
    get edit_user_registration_path
    assert_response :success
  end

  test 'social accounts without email or name sign up too' do
    assert_difference('User.count', 3) do
      [nil, '', 'not-an-email'].each_with_index do |email, i|
        callback 'kakao', i.to_s, email, name: nil
        delete destroy_user_session_path
      end
    end
    assert_equal [[I18n.t('auth.oauth.default_name'), nil]] * 3, User.last(3).pluck(:name, :email)

    callback 'kakao', '9', 'lion@example.com', name: nil
    assert_equal %w[lion lion@example.com], User.last.then { |user| [user.name, user.email] }
  end

  test 'social member fills in the profile and adds an email login without a current password' do
    callback 'kakao', '1', nil
    user = User.last
    get edit_user_registration_path
    assert_select 'input[name="user[current_password]"]', 0
    put user_registration_path, params: { user: { email: '', password: '', birthday: '1990-01-01', sex: 'false', education_id: @education.id } }
    assert_redirected_to root_path
    assert_equal [Date.new(1990, 1, 1), false, @education, nil], user.reload.then { |u| [u.birthday, u.sex, u.education, u.password_digest] }

    # 비밀번호만 정하면 로그인할 이메일이 없으므로 받지 않는다
    put user_registration_path, params: { user: { email: '', password: PASSWORD, password_confirmation: PASSWORD } }
    assert_response :unprocessable_entity
    assert_select 'input[name="user[email]"]', 1
    put user_registration_path, params: { user: { email: 'me@example.com', password: PASSWORD, password_confirmation: PASSWORD } }
    assert_redirected_to root_path

    # 비밀번호를 정한 뒤에는 현재 비밀번호가 필요하다
    put user_registration_path, params: { user: { job: 'x' } }
    assert_response :unprocessable_entity
    delete destroy_user_session_path
    log_in user.reload
    assert_redirected_to root_path
  end

  test 'member without respondent information can use the survey and admin pages' do
    callback 'kakao', '1', nil
    user = User.last
    survey = Survey.create!(user: user, title: 's', start_date: Date.current, end_date: Date.tomorrow, public_display: true)
    questions = [false, true].map do |female_only|
      category = QuestionCategory.create!(survey: survey, title: 'c', female_only: female_only, enable: true)
      Question.create!(question_category: category, title: 'q', enable: true).tap { |q| q.answers.create!(title: 'a', enable: true) }
    end
    get question_path(questions.first)
    assert_response :success
    post users_questions_path, params: { users_question: { question_id: questions.first.id, users_questions_answers_attributes: { '0' => { answer_id: questions.first.answers.first.id } } } }
    # 성별을 모르면 여성 전용 문항으로 넘어가지 않는다
    assert_redirected_to questions_complete_path
    delete destroy_user_session_path

    log_in create_admin('super@example.com', 'super_administrator')
    [admin_users_path, admin_user_path(user), edit_admin_user_path(user), new_admin_user_path].each { |path| get path; assert_response :success, path }
    patch admin_user_path(user), params: { user: { name: 'renamed', email: '', password: '', education_id: '' } }
    assert_redirected_to admin_user_path(user)
    post export_excel_admin_users_path, params: { user_ids: [user.id] }
    assert_response :success
  end

  test 'linking a social account returns to the profile page it started from' do
    log_in create_user('user@example.com')
    callback 'github', '1', 'user@example.com', origin: edit_admin_profile_url
    assert_redirected_to edit_admin_profile_path
    callback 'github', '1', 'user@example.com', origin: edit_user_registration_url
    assert_redirected_to edit_user_registration_path
  end

  test 'social account with an existing email is not linked automatically' do
    user = create_user('user@example.com')
    assert_no_difference(['UserAuthentication.count', 'Session.count']) { callback 'github', '1', 'User@example.com' }
    assert_redirected_to new_user_session_path

    log_in user
    assert_difference('user.user_authentications.count', 1) { callback 'github', '1', 'user@example.com' }

    delete destroy_user_session_path
    log_in create_user('second@example.com')
    assert_no_difference('UserAuthentication.count') { callback 'github', '1', 'user@example.com' }
    assert_equal I18n.t('auth.oauth.linked_to_other'), flash[:alert]
  end

  private

  def callback(provider, uid, email, origin: nil, name: 'social')
    auth = OmniAuth::AuthHash.new(provider: provider, uid: uid, info: { name: name, email: email })
    get "/users/auth/#{provider}/callback", env: { 'omniauth.auth' => auth, 'omniauth.origin' => origin }
  end

  def sign_up(**attributes)
    post user_registration_path, params: { user: {
      name: 'new', email: 'new@example.com', password: PASSWORD, password_confirmation: PASSWORD,
      birthday: '1990-01-01', sex: 'true', education_id: @education.id, live_type_id: @live_type.id
    }.merge(attributes) }
  end
end
