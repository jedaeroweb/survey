require 'test_helper'
require 'support_data'

class LoginPageTest < ActionDispatch::IntegrationTest
  include SupportData

  setup do
    create_base_data
    @providers = Rails.configuration.x.oauth_providers
  end

  teardown { Rails.configuration.x.oauth_providers = @providers }

  test 'configured social logins come first and the email form is opened by a button' do
    Rails.configuration.x.oauth_providers = %i[kakao naver google_oauth2 facebook twitter github apple]
    I18n.available_locales.each do |locale|
      get new_user_session_path, params: { locale: locale }
      assert_select '.sns-button', 7
      # 콜백 주소가 등록한 주소와 달라지지 않도록 쿼리 문자열이 없어야 한다
      assert_select 'form[method=post][action=?]', '/users/auth/kakao'
      assert_select '#no-sns-id', 1
      assert_select '.sns-consent', I18n.t('auth.oauth.consent', locale: locale)
      assert_select '#no-sns-login[style*="display:none"]', 1
      assert_no_match(/translation[ _]missing/i, response.body)
    end
    css = Rails.root.join('app/assets/builds/front.css').read
    css.scan(%r{/images/sns/\w+\.png}).each { |path| assert Rails.public_path.join(path.delete_prefix('/')).exist?, path }
  end

  test 'without social keys the email form is shown right away' do
    Rails.configuration.x.oauth_providers = []
    get new_user_session_path
    assert_select '#sns-login, #no-sns-id', 0
    assert_select '#no-sns-login[style]', 0
    assert_select '#sl_login_form', 1
  end

  test 'a failed login keeps the form open with the email' do
    Rails.configuration.x.oauth_providers = [:kakao]
    post user_session_path, params: { user: { email: 'none@example.com', password: 'wrong' } }
    assert_response :unprocessable_entity
    assert_select '#message-alert', I18n.t('auth.sessions.invalid')
    assert_select '#no-sns-login[style]', 0
    assert_select 'input[name="user[email]"][value=?]', 'none@example.com'
  end

  test 'a social login without keys explains why it does not work' do
    post '/users/auth/twitter'
    assert_redirected_to new_user_session_path
    assert_equal I18n.t('auth.oauth.not_configured', provider: I18n.t('auth.oauth.providers.twitter')), flash[:alert]
    post '/users/auth/unknown'
    assert_response :not_found
  end

  test 'sign up page is translated and accepts an optional picture' do
    I18n.available_locales.each do |locale|
      get new_user_registration_path, params: { locale: locale }
      assert_response :success
      assert_no_match(/translation[ _]missing/i, response.body)
    end
    # 개발용 public/uploads 에 쓰지 않는다
    root = UserPictureUploader.root
    UserPictureUploader.root = Dir.mktmpdir
    get new_user_registration_path(locale: :ko)
    fields = { name: 'new', password: PASSWORD, password_confirmation: PASSWORD, birthday: '1990-01-01', sex: 'true',
               education_id: @education.id, live_type_id: @live_type.id }
    picture = Rack::Test::UploadedFile.new(Rails.root.join('public/images/dog.png'), 'image/png')
    post user_registration_path, params: { user: fields.merge(email: 'a@example.com', user_picture_attributes: { picture: picture }) }
    post user_registration_path, params: { user: fields.merge(email: 'b@example.com') }
    assert User.find_by!(email: 'a@example.com').user_picture.picture.present?
    assert_nil User.find_by!(email: 'b@example.com').user_picture
  ensure
    if root
      FileUtils.remove_entry(UserPictureUploader.root)
      UserPictureUploader.root = root
    end
  end
end
