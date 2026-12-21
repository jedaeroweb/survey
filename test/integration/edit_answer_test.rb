require 'test_helper'
require 'support_data'

class EditAnswerTest < ActionDispatch::IntegrationTest
  include SupportData

  setup do
    create_base_data
    @user = create_user('user@example.com')
    @survey = Survey.create!(user_id: @user.id, title: 's', start_date: Date.current, end_date: Date.tomorrow, public_display: true)
    @category = QuestionCategory.create!(survey: @survey, title: 'c', enable: true)
    log_in @user
  end

  test 'edit shows the saved answer with its details and replaces them on save' do
    question = create_question(multi: false)
    plain = question.answers.create!(title: 'plain', enable: true)
    other = question.answers.create!(title: 'other', enable: true)
    period = other.sub_questions.create!(title: 'period', enable: true)
    year = period.sub_answers.create!(title: 'year', has_custom: true, enable: true)

    post users_questions_path, params: { users_question: { question_id: question.id, users_questions_answers_attributes: { '0' => {
      answer_id: other.id, users_questions_answers_sub_questions_attributes: { '0' => {
        sub_question_id: period.id, users_questions_answers_sub_questions_sub_answers_attributes: { '0' => {
          sub_answer_id: year.id, users_questions_answers_sub_questions_sub_answers_custom_answers_attributes: { '0' => { title: '7', enable: true } }
        } }
      } }
    } } } }
    response = @user.users_questions.find_by!(question: question)

    get edit_users_question_path(response)
    assert_select 'form.question[data-controller=conditional-answer]'
    assert_select "input.main_answer[checked][value='#{other.id}']", 1
    assert_select "input.main_answer[checked]", 1
    assert_select "input.sub_answer[checked][value='#{year.id}']", 1
    assert_select 'fieldset.sub_question:not([hidden]) fieldset.custom_answer:not([hidden]) input[type=text][value="7"]', 1

    patch users_question_path(response), params: { users_question: { question_id: 0 } }
    assert_response :unprocessable_entity
    assert_equal [other.id], response.reload.answer_ids
    assert_equal 1, UsersQuestionsAnswersSubQuestionsSubAnswersCustomAnswer.count

    patch users_question_path(response), params: { users_question: { users_questions_answers_attributes: { '0' => { answer_id: plain.id } } } }
    assert_redirected_to question_category_path(@category)
    assert_equal [plain.id], response.reload.answer_ids
    assert_equal question.id, response.question_id
    [UsersQuestionsAnswersSubQuestion, UsersQuestionsAnswersSubQuestionsSubAnswer,
     UsersQuestionsAnswersSubQuestionsSubAnswersCustomAnswer].each { |model| assert_equal 0, model.count, model.name }
  end

  test 'edit checks every saved answer of a multiple choice question' do
    question = create_question(multi: true)
    a, b, c = %w[a b c].map { |title| question.answers.create!(title: title, enable: true, has_custom: title == 'c') }
    post users_questions_path, params: { users_question: { question_id: question.id, users_questions_answers_attributes: {
      '0' => { answer_id: a.id }, '2' => { answer_id: c.id, users_questions_answers_custom_answers_attributes: { '0' => { title: 'mine', enable: true } } }
    } } }
    response = @user.users_questions.find_by!(question: question)

    get edit_users_question_path(response)
    assert_equal [a.id, c.id].map(&:to_s), css_select('input.main_answer[checked]').map { |input| input['value'] }
    assert_select 'fieldset.custom_answer:not([hidden]) input[value=mine]'

    patch users_question_path(response), params: { users_question: { users_questions_answers_attributes: { '0' => { answer_id: a.id }, '1' => { answer_id: b.id } } } }
    assert_equal [a.id, b.id], response.reload.answer_ids.sort
    assert_equal 0, UsersQuestionsAnswersCustomAnswer.count
  end

  private

  def create_question(multi:)
    Question.create!(survey: @survey, question_category: @category, title: 'q', multi_answer: multi, enable: true)
  end
end
