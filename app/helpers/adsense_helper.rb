# 머리말 아래 구글 애드센스 (layouts/_ad). 운영 환경에서만 나온다
module AdsenseHelper
  ADSENSE_CLIENT = 'ca-pub-5400903051441488'.freeze # 게시자 ID
  ADSENSE_SLOT = '8412654331'.freeze # 광고 단위 번호

  # 애드센스 정책상 로그인처럼 내용이 없는 화면에는 광고를 넣지 않는다
  NO_AD_CONTROLLERS = %w[users/sessions users/registrations users/passwords].freeze

  def adsense?
    Rails.env.production? && adsense_page?
  end

  # 개발 환경에서는 광고 대신 자리만 보여준다
  def adsense_placeholder?
    Rails.env.development? && adsense_page?
  end

  private

  def adsense_page?
    NO_AD_CONTROLLERS.exclude?(controller_path)
  end
end
