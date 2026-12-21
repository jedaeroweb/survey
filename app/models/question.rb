class Question < ApplicationRecord
  validates_presence_of :question_category_id, :title
  belongs_to :question_category, counter_cache: true
  belongs_to :survey, counter_cache: true

  # 질문의 설문은 항상 질문 분류의 설문을 따른다.
  before_validation { self.survey = question_category.survey if question_category }

  has_many :question_descriptions, :dependent => :destroy
  has_many :users_question, :dependent => :destroy
  has_many :answers, -> { order 'id asc' }, :dependent => :destroy
end
