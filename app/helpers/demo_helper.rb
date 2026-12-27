# DEMO=true 이면 로그인 폼에 체험용 계정을 미리 채운다. 비밀번호가 화면에 그대로 드러나므로 공개해도 되는 계정만 쓴다
module DemoHelper
  extend self

  # 값을 정하지 않으면 db/seeds.rb 의 테스트 계정 (user1 은 관리자와 연결된 회원)
  DEMO_ACCOUNTS = {
    user: { login: 'test@jedaeroweb.co.kr', password: 'a12345' },
    admin: { login: 'user1@jedaeroweb.co.kr', password: 'a12345' }
  }.freeze

  def demo?
    ENV['DEMO'].to_s.strip.casecmp?('true')
  end

  # demo_account(:admin, :login) => DEMO_ADMIN_LOGIN 또는 기본값. 데모가 아니면 nil
  def demo_account(type, field)
    return unless demo?

    ENV["DEMO_#{type}_#{field}".upcase].presence || DEMO_ACCOUNTS.dig(type, field)
  end
end
