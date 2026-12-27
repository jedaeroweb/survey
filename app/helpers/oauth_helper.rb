module OauthHelper
  # 개발 환경에서는 키가 없어도 화면을 확인할 수 있게 보여준다. 누르면 설정이 필요하다고 안내한다
  PREVIEW_PROVIDERS = %i[kakao twitter github google_oauth2].freeze

  # 로그인 화면에 보여줄 SNS. 운영 환경에서는 키를 설정한 서비스만 나온다 (config/initializers/omniauth.rb)
  def login_oauth_providers
    providers = Rails.configuration.x.oauth_providers
    Rails.env.development? ? PREVIEW_PROVIDERS | providers : providers
  end
end
