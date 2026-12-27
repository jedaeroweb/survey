# 사용 설명서 (DEMO=true). 내용은 config/locales/support.*.yml 의 manual 에 있다
class ManualsController < ApplicationController
  # 단계와 아이콘. 이 순서대로 나온다
  STEPS = { signup: 'person_add', answer: 'assignment', review: 'edit', admin: 'admin_panel_settings', questions: 'playlist_add',
            followups: 'call_split', results: 'assessment', operators: 'group', install: 'dns' }.freeze

  def show
  end
end
