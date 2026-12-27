# DEMO=true 일 때의 첫 화면. 내용은 config/locales/support.*.yml 의 intro 에 있다
class HomeController < ApplicationController
  # 기능과 아이콘. 이 순서대로 나온다
  FEATURES = { followup: 'call_split', answers: 'check_box', progress: 'timeline', profiles: 'group',
               admin: 'admin_panel_settings', languages: 'language' }.freeze

  # 안내 화면은 로그인 전에만 보여준다. 로그인하면 설문 목록이 첫 화면이다
  def index
    return unless user_signed_in?

    flash.keep
    redirect_to surveys_path
  end
end
