class QuestionCategory < ApplicationRecord
    validates_presence_of :title
    belongs_to :survey, counter_cache: true
    has_many :questions, :dependent=>:destroy
    has_many :users_questions, :through=>:questions

    # 분류를 다른 설문으로 옮기면 딸린 질문도 함께 옮긴다.
    after_update(if: :saved_change_to_survey_id?) { questions.each { |question| question.update!(survey: survey) } }
end
