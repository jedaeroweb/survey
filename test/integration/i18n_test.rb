require 'test_helper'
require 'support_data'

class I18nTest < ActionDispatch::IntegrationTest
  include SupportData

  LOCALES = I18n.available_locales - [:ko]

  setup do
    create_base_data
    @admin = create_admin('admin@example.com', 'super_administrator')
    @survey = Survey.create!(user: @admin, title: 's', start_date: Date.current, end_date: Date.tomorrow, public_display: true)
    SurveyContent.create!(survey_id: @survey.id, content: 'c')
    @category = QuestionCategory.create!(survey: @survey, title: 'c', enable: true)
    @question = Question.create!(question_category: @category, title: 'q', enable: true)
    @answer = @question.answers.create!(title: 'a', enable: true)
    @sub_question = @answer.sub_questions.create!(title: 'sq', enable: true)
    @sub_answer = @sub_question.sub_answers.create!(title: 'sa', enable: true)
    # 한글 데이터는 번역 대상이 아니므로 화면에 나오지 않게 한다
    [Education, LiveType, FamilyCategory].each { |model| model.find_each.with_index { |record, i| record.update!(title: "t#{i}") } }
    Role.find_each.with_index { |role, i| role.update!(title: "r#{i}") }
  end

  teardown { I18n.locale = I18n.default_locale }

  # fallbacks 때문에 빠진 번역은 한국어로 나온다
  test 'public pages have no Korean text in other languages' do
    LOCALES.each do |locale|
      [root_path, new_user_session_path, new_user_password_path, new_user_registration_path, users_complete_path].each { |path| assert_translated path, locale }
      post user_session_path(locale: locale), params: { user: { email: 'x@example.com', password: 'wrong' } }
      assert_no_korean "login #{locale}"
      post user_registration_path(locale: locale), params: { user: { email: '' } }
      assert_response :unprocessable_entity
      assert_no_korean "signup #{locale}"
    end
  end

  test 'survey pages have no Korean text in other languages' do
    log_in @admin
    LOCALES.each do |locale|
      paths = [survey_path(@survey), question_category_path(@category), question_path(@question), questions_complete_path, edit_user_registration_path]
      paths.each { |path| assert_translated path, locale }
    end
    post users_questions_path, params: { users_question: { question_id: @question.id, users_questions_answers_attributes: { '0' => { answer_id: @answer.id } } } }
    LOCALES.each { |locale| [survey_path(@survey), question_category_path(@category)].each { |path| assert_translated path, locale } }
  end

  test 'admin pages have no Korean text in other languages' do
    log_in @admin
    UsersQuestion.create!(user: @admin, question: @question, users_questions_answers_attributes: [{ answer_id: @answer.id }])
    records = { users: @admin, operators: Operator.first, educations: Education.first, live_types: LiveType.first, question_categories: @category,
                questions: @question, answers: @answer, sub_questions: @sub_question, sub_answers: @sub_answer,
                users_questions: UsersQuestion.first, users_questions_answers: UsersQuestionsAnswer.first }
    LOCALES.each do |locale|
      assert_translated admin_path, locale
      assert_translated edit_admin_profile_path, locale
      records.each { |name, record| ["", "/new", "/#{record.id}", "/#{record.id}/edit"].each { |path| assert_translated "/admin/#{name}#{path}", locale } }
      %w[family_categories families].each { |name| ['', '/new'].each { |path| assert_translated "/admin/#{name}#{path}", locale } }

      # 저장하지 못했을 때의 안내
      post admin_answers_path(locale: locale), params: { answer: { title: '' } }
      assert_select '#error_explanation li'
      assert_no_korean "answer errors #{locale}"

      post export_excel_admin_users_path(locale: locale), params: { user_ids: [@admin.id] }
      sheet = response.body.dup.force_encoding('UTF-16').encode('UTF-8')
      assert_includes sheet, I18n.t('pages.export.id', locale: locale)
      assert_no_match(/\p{Hangul}/, sheet)
    end
  end

  test 'answer errors are translated' do
    I18n.available_locales.each do |locale|
      I18n.with_locale(locale) do
        assert_includes UsersQuestion.new.tap(&:valid?).errors.full_messages, I18n.t('activerecord.errors.models.users_question.attributes.base.no_answer')
      end
    end
  end

  test 'views have no hard-coded Korean text' do
    Rails.root.glob('app/views/**/*.erb').each do |file|
      text = file.read.gsub(/<%#.*?%>/m, '').lines.reject { |line| line.strip.start_with?('#') }.join
      assert_no_match(/\p{Hangul}/, text, file.to_s)
    end
  end

  test 'page texts have the same keys in every language' do
    keys = I18n.available_locales.map { |locale| flat_keys(YAML.load_file(Rails.root.join("config/locales/pages.#{locale}.yml"))[locale.to_s]) }
    assert_equal 1, keys.uniq.size
  end

  private

  def flat_keys(hash)
    hash.flat_map { |key, value| value.is_a?(Hash) ? flat_keys(value).map { |child| "#{key}.#{child}" } : [key] }.sort
  end

  def assert_translated(path, locale)
    I18n.locale = :ko # 앞 요청의 언어가 남아 있으면 언어를 정하기 전에 번역한 문구를 놓친다
    get path, params: { locale: locale }
    assert_response :success, "#{locale} #{path}"
    assert_no_korean "#{locale} #{path}"
  end

  def assert_no_korean(label)
    html = response.body.gsub('한국어', '').gsub(/<!--.*?-->/m, '')
    found = html.lines.grep(/\p{Hangul}/).map(&:strip).uniq
    assert_empty found, label
    assert_no_match(/translation[ _]missing/i, html, label)
  end
end
