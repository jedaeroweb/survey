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
    assert_no_difference('User.count') { sign_up(birthday: '', education_id: '') }
    assert_response :unprocessable_entity
  end

  test 'new social account finishes sign up and can log in again' do
    callback 'github', '1', 'new@example.com'
    assert_redirected_to new_user_registration_path(oauth: 1)
    follow_redirect!
    assert_select 'input[name="user[email]"][value=?]', 'new@example.com'

    assert_difference('UserAuthentication.count', 1) { sign_up }
    assert_redirected_to root_path
    delete destroy_user_session_path

    callback 'github', '1', 'new@example.com'
    assert_redirected_to root_path
    get edit_user_registration_path
    assert_response :success
  end

  test 'abandoned social sign up is not linked to the next sign up' do
    callback 'github', '1', 'new@example.com'
    get new_user_registration_path
    assert_no_difference('UserAuthentication.count') { sign_up(email: 'other@example.com') }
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

  def callback(provider, uid, email, origin: nil)
    auth = OmniAuth::AuthHash.new(provider: provider, uid: uid, info: { name: 'social', email: email })
    get "/users/auth/#{provider}/callback", env: { 'omniauth.auth' => auth, 'omniauth.origin' => origin }
  end

  def sign_up(**attributes)
    post user_registration_path, params: { user: {
      name: 'new', email: 'new@example.com', password: PASSWORD, password_confirmation: PASSWORD,
      birthday: '1990-01-01', sex: 'true', education_id: @education.id, live_type_id: @live_type.id
    }.merge(attributes) }
  end
end
