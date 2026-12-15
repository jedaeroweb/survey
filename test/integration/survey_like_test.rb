require 'test_helper'
require 'support_data'

class SurveyLikeTest < ActionDispatch::IntegrationTest
  include SupportData

  setup do
    create_base_data
    @user = create_user('user@example.com')
    @survey = create_survey(true)
  end

  test 'like toggles and is counted once per user' do
    log_in @user
    put like_survey_path(@survey)
    assert_redirected_to root_path
    assert_equal 1, @survey.reload.cached_votes_up
    get root_path
    assert_select 'button.already-vote[aria-pressed=true]', text: /1/

    put like_survey_path(@survey)
    assert_equal 0, @survey.reload.cached_votes_up

    put like_survey_path(@survey)
    delete destroy_user_session_path
    log_in create_user('other@example.com')
    put like_survey_path(@survey)
    assert_equal 2, @survey.reload.cached_votes_up
  end

  test 'visitor is sent to login' do
    get root_path
    assert_response :success
    put like_survey_path(@survey)
    assert_redirected_to new_user_session_path
    assert_equal 0, @survey.reload.cached_votes_up
  end

  test 'hidden survey cannot be liked' do
    hidden = create_survey(false)
    log_in @user
    put like_survey_path(hidden)
    assert_equal 0, hidden.reload.cached_votes_up
  end

  private

  def create_survey(public_display)
    survey = Survey.create!(user_id: @user.id, title: 's', start_date: Date.current, end_date: Date.tomorrow, public_display: public_display)
    SurveyContent.create!(survey_id: survey.id, content: 'c')
    survey
  end
end
