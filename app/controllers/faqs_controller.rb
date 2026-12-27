# 자주 묻는 질문 (DEMO=true). 내용은 config/locales/support.*.yml 의 faq 에 있다
class FaqsController < ApplicationController
  def index
    @categories = t('faq.categories').values
  end
end
