require 'test_helper'
require 'support_data'

class DemoTest < ActionDispatch::IntegrationTest
  include SupportData

  KEYS = %w[DEMO DEMO_USER_LOGIN DEMO_USER_PASSWORD DEMO_ADMIN_LOGIN DEMO_ADMIN_PASSWORD].freeze
  PAGES = { '/' => 'home', '/faqs' => 'faq', '/manual' => 'manual', '/users/login' => 'login', '/users/new' => 'signup' }.freeze

  setup do
    @env = ENV.to_h.slice(*KEYS)
    KEYS.each { |key| ENV.delete(key) }
    create_base_data
    @member = create_user('test@jedaeroweb.co.kr')
    @admin = create_admin('user1@jedaeroweb.co.kr', 'super_administrator')
    @survey = Survey.create!(user_id: @member.id, title: '예제', start_date: Date.current, end_date: Date.tomorrow, public_display: true)
    SurveyContent.create!(survey_id: @survey.id, content: '내용')
    ENV['DEMO'] = 'true'
  end

  teardown { KEYS.each { |key| ENV[key] = @env[key] } }

  test 'without DEMO the home page is the survey list and demo pages do not exist' do
    [nil, '', 'false'].each do |value|
      ENV['DEMO'] = value
      get root_path
      assert_response :success
      assert_select 'h3 a[href=?]', survey_path(@survey), text: '예제'
      I18n.available_locales.each do |locale|
        { root_path => 'home', new_user_session_path => 'login', new_user_registration_path => 'signup' }.each do |path, page|
          get path, params: { locale: locale }
          name = I18n.t(:service_name, locale: locale)
          assert_select 'title', "#{I18n.t("seo.site.#{page}.title", locale: locale, raise: true)} - #{name}"
          assert_select 'meta[name=description][content=?]', I18n.t("seo.site.#{page}.description", locale: locale)
          assert_select '.site-header__title', name
          assert_select 'meta[property="og:image"][content$="/icon-512.png"]', 1
        end
      end
      get root_path(locale: :ko)
      assert_select '.site-nav', 0
      %w[/faqs /manual].each { |path| get path; assert_response :not_found }
      post '/demo'
      assert_response :not_found
      get new_user_session_path(demo: 'admin')
      assert_equal [nil, nil], form_values
      assert_select 'input[name=demo]', 0
      assert_nil User.demo
      assert_not @admin.demo?
    end
  end

  test 'demo pages are complete in every language' do
    I18n.available_locales.each do |locale|
      PAGES.each do |path, page|
        get path, params: { locale: locale }
        assert_response :success
        title, description = %w[title description].map { |field| I18n.t("seo.demo.#{page}.#{field}", locale: locale, raise: true) }
        assert_select 'title', text: title
        assert_select 'meta[name=description][content=?]', description
        assert_select 'h1', 1
        assert_select '.site-nav a', 5
        assert_select '.site-nav a.active', 1
        assert_no_match(/translation[ _]missing/i, response.body)
      end
    end
  end

  test 'icons are linked on the site and admin pages and exist' do
    get root_path
    icons = css_select('link[rel=icon], link[rel=apple-touch-icon]').pluck('href')
    assert_equal 3, icons.size
    (icons + %w[/og-image.png /icon-512.png]).each { |path| assert Rails.public_path.join(path.delete_prefix('/')).size?, path }
    log_in @admin
    get admin_path
    assert_equal icons, css_select('link[rel=icon], link[rel=apple-touch-icon]').pluck('href')
  end

  # fallbacks 때문에 빠진 번역이 한국어로 나오므로 키를 직접 비교한다
  test 'translations have the same structure' do
    files = I18n.available_locales.to_h { |locale| [locale, YAML.load_file(Rails.root.join("config/locales/support.#{locale}.yml"))[locale.to_s]] }
    files.each { |locale, texts| assert_equal shape(files[:ko]), shape(texts), locale }
    assert_equal ManualsController::STEPS.keys.map(&:to_s), files[:ko]['manual']['steps'].keys
    assert_equal HomeController::FEATURES.keys.map(&:to_s), files[:ko]['intro']['features'].keys
  end

  test 'structured data and contents match the page' do
    get root_path
    assert_equal I18n.t('intro.features').values.pluck(:title), json_ld['featureList']
    get '/faqs'
    assert_equal css_select('.faq-list summary').map { |q| q.children.first.text }, json_ld['mainEntity'].pluck('name')
    get '/manual'
    assert_equal css_select('.manual-section').map { |step| "##{step['id']}" }, css_select('.manual-toc a').pluck('href')
  end

  test 'screenshots exist for both themes' do
    get root_path
    %w[light dark].each do |theme|
      images = css_select(".intro-screen.img-#{theme}").pluck('src')
      assert_equal 2, images.size
      images.each { |src| assert Rails.public_path.join(src.delete_prefix('/')).exist?, src }
    end
  end

  test 'try button signs in as the member and starts over' do
    answer_question(@member)
    kept = answer_question(@admin)

    get root_path
    assert_select '.intro-actions form[action=?]', '/demo'
    post '/demo'
    assert_redirected_to surveys_path
    assert_equal [kept], UsersQuestion.all.to_a
    assert_equal 0, @member.reload.users_questions_count

    follow_redirect!
    assert_select 'h3 a[href=?]', survey_path(@survey)
    assert_select '.site-nav', 0
    get root_path
    assert_redirected_to surveys_path
    get admin_path
    assert_response :forbidden
  end

  test 'an admin account is never used for the try button' do
    ENV['DEMO_USER_LOGIN'] = @admin.email
    answer = answer_question(@admin)
    get root_path
    assert_select '.intro-actions form', 0
    assert_no_difference('Session.count') { post '/demo' }
    assert_redirected_to new_user_session_path
    assert UsersQuestion.exists?(answer.id)
  end

  test 'filled login forms sign in' do
    get new_user_session_path
    email, password = form_values
    post user_session_path, params: { user: { email: email, password: password } }
    assert_redirected_to root_path
    delete destroy_user_session_path

    # 로그인하지 않고 관리자 화면을 열어도 관리자 계정이 채워진 로그인 화면이 나온다
    get admin_path
    assert_redirected_to new_user_session_path(demo: 'admin')
    follow_redirect!
    email, password = form_values
    assert_equal @admin.email, email
    assert_select 'input[name=demo][value=admin]', 1
    assert_select '#sl_login_form button[type=submit]', I18n.t('auth.sessions.sign_in')
    post user_session_path, params: { demo: 'admin', user: { email: email, password: 'wrong' } }
    assert_response :unprocessable_entity
    assert_select 'input[name=demo][value=admin]', 1
    post user_session_path, params: { demo: 'admin', user: { email: email, password: password } }
    assert_redirected_to admin_path
    follow_redirect!
    assert_response :success
  end

  test 'accounts can be changed with environment variables' do
    ENV.update('DEMO_USER_LOGIN' => 'a@example.com', 'DEMO_USER_PASSWORD' => 'pw-a',
               'DEMO_ADMIN_LOGIN' => 'b@example.com', 'DEMO_ADMIN_PASSWORD' => 'pw-b')
    get new_user_session_path
    assert_equal %w[a@example.com pw-a], form_values
    get new_user_session_path(demo: 'admin')
    assert_equal %w[b@example.com pw-b], form_values
  end

  test 'shared accounts cannot be changed by their users' do
    post '/demo'
    change = { user: { email: 'taken@example.com', password: 'b12345', password_confirmation: 'b12345', current_password: PASSWORD } }
    assert_no_difference('User.count') { delete user_registration_path }
    put user_registration_path, params: change
    assert_redirected_to root_path
    delete destroy_user_session_path

    log_in @admin
    patch admin_profile_path, params: change
    assert_redirected_to admin_path
    follow_redirect!
    assert_select '#message-alert', I18n.t('demo.protected')
    assert_unchanged
  end

  test 'shared accounts cannot be changed in the admin area' do
    log_in @admin
    other = create_user('other@example.com')
    [@member, @admin].each do |user|
      # 이메일을 함께 바꿔도 저장된 이메일로 판단한다
      patch admin_user_path(user), params: { user: { email: 'taken@example.com', password: 'b12345', password_confirmation: 'b12345' } }
      assert_response :forbidden
      patch toggle_enable_admin_user_path(user), params: { enable: false }
      assert_response :forbidden
      delete admin_user_path(user)
      assert_response :forbidden
      delete destroy_multiple_admin_users_path, params: { user_ids: [other.id, user.id] }
      assert_response :forbidden
    end
    assert User.exists?(other.id)

    # 체험 회원을 관리자로 만들 수 없다
    assert_no_difference('Admin.count') do
      post admin_operators_path, params: { operator: { email: @member.email, role_id: Role.first.id } }
    end

    # 다른 최고관리자도 체험 관리자의 권한을 뺏을 수 없다
    delete destroy_user_session_path
    log_in create_admin('second@example.com', 'super_administrator')
    delete admin_operator_path(@admin.admin)
    assert_response :forbidden
    patch admin_operator_path(@admin.admin), params: { operator: { enable: '0' } }
    assert_response :forbidden
    [admin_users_path, admin_operators_path, admin_user_path(@admin)].each { |path| get path; assert_response :success }

    delete admin_user_path(other)
    assert_not User.exists?(other.id)
    assert_unchanged
  end

  private

  def assert_unchanged
    [@member, @admin].each { |user| assert_equal [user.email, true, true], user.reload.then { |u| [u.email, u.enable, u.authenticate(PASSWORD).present?] } }
    assert @admin.admin.reload.enable
  end

  def answer_question(user)
    category = QuestionCategory.create!(survey_id: @survey.id, title: 'c', enable: true)
    question = Question.create!(question_category: category, title: 'q', enable: true)
    answer = Answer.create!(question: question, title: 'a', enable: true)
    UsersQuestion.create!(user: user, question: question, answer_ids: [answer.id])
  end

  def form_values
    assert_response :success
    %w[email password].map { |field| css_select("input[name='user[#{field}]']").first['value'] }
  end

  def json_ld
    JSON.parse(css_select("script[type='application/ld+json']").first.text)
  end

  def shape(value)
    case value
    when Hash then value.transform_values { |child| shape(child) }
    when Array then value.map { |child| shape(child) }
    end
  end
end
