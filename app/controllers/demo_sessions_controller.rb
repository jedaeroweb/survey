# 가입 없이 설문을 체험하는 로그인 (DEMO=true)
class DemoSessionsController < ApplicationController
  def create
    user = User.demo
    return redirect_to(new_user_session_path, alert: t('demo.unavailable')) unless user

    # 여러 사람이 함께 쓰는 계정이라, 앞사람의 답변을 지워 누구나 첫 질문부터 답할 수 있게 한다
    user.users_questions.destroy_all
    terminate_session
    session.delete(:return_to_after_authenticating)
    start_new_session_for user
    redirect_to surveys_path
  end
end
