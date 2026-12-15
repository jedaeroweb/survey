require 'test_helper'

class AuthenticationTest < ActionDispatch::IntegrationTest
  include ActionMailer::TestHelper

  PASSWORD = 'a12345'.freeze

  setup do
    branch = Branch.create!(company_id: Company.create!(title: 'c').id, title: 'b')
    common = { branch_id: branch.id, birthday: '1981-06-02', sex: false, password: PASSWORD,
               education: Education.create!(title: 'e'), live_type: LiveType.create!(title: 'l') }
    @admin_user = User.create!(common.merge(name: 'admin', email: 'admin@example.com'))
    @user = User.create!(common.merge(name: 'user', email: 'user@example.com'))
    UserAdmin.create!(user: @admin_user, admin: Admin.create!(branch_id: branch.id, name: 'a'))
  end

  test 'admin user logs in and out' do
    log_in
    assert_redirected_to root_path
    get edit_user_registration_path
    assert_response :success

    assert_difference('Session.count', -1) { delete destroy_user_session_path }
    get edit_user_registration_path
    assert_redirected_to new_user_session_path
  end

  test 'email is matched regardless of case and spaces' do
    log_in email: ' Admin@Example.com '
    assert_redirected_to root_path
  end

  test 'wrong password is rejected' do
    assert_no_difference('Session.count') { log_in password: 'wrong1' }
    assert_equal I18n.t('auth.sessions.invalid'), flash[:alert]
  end

  test 'regular user logs in but cannot open admin pages' do
    log_in email: @user.email
    assert_redirected_to root_path
    get admin_path
    assert_response :forbidden
  end

  test 'devise digest with pepper still works and is upgraded' do
    legacy = BCrypt::Password.create("#{PASSWORD}sleepinglion", cost: 4).to_s
    @admin_user.update_columns(password_digest: legacy)

    log_in password: 'wrong1'
    assert_equal legacy, @admin_user.reload.password_digest

    log_in
    assert_redirected_to root_path
    assert BCrypt::Password.new(@admin_user.reload.password_digest).is_password?(PASSWORD)
  end

  test 'returns to the requested page after login' do
    get edit_user_registration_path
    log_in
    assert_redirected_to edit_user_registration_path
  end

  test 'changing password requires the current one and drops other sessions' do
    log_in
    other = @admin_user.sessions.create!
    change = { password: 'b12345', password_confirmation: 'b12345' }

    put user_registration_path, params: { user: change.merge(current_password: 'wrong1') }
    assert_response :unprocessable_entity
    assert @admin_user.reload.authenticate(PASSWORD)

    put user_registration_path, params: { user: change.merge(current_password: PASSWORD) }
    assert_redirected_to root_path
    assert @admin_user.reload.authenticate('b12345')
    assert_not Session.exists?(other.id)
    get edit_user_registration_path
    assert_response :success
  end

  test 'password reset by email' do
    assert_enqueued_emails(1) { post user_password_path, params: { user: { email: @admin_user.email } } }
    assert_enqueued_emails(0) { post user_password_path, params: { user: { email: 'none@example.com' } } }

    token = @admin_user.password_reset_token
    assert_includes PasswordsMailer.reset(@admin_user).text_part.body.to_s, '/users/password/edit?token='
    get edit_user_password_path(token: token)
    assert_response :success

    put user_password_path(token: token), params: { user: { password: '', password_confirmation: '' } }
    assert_response :unprocessable_entity
    put user_password_path(token: token), params: { user: { password: 'c12345', password_confirmation: 'c12345' } }
    assert_redirected_to new_user_session_path
    assert @admin_user.reload.authenticate('c12345')

    get edit_user_password_path(token: token)
    assert_redirected_to new_user_password_path
  end

  test 'json never contains the password digest' do
    assert_not_includes @user.to_json, 'password_digest'
    assert_not_includes [@user].to_json, 'password_digest'
  end

  private

  def log_in(email: @admin_user.email, password: PASSWORD)
    post user_session_path, params: { user: { email: email, password: password } }
  end
end
