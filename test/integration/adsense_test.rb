require 'test_helper'

class AdsenseTest < ActionDispatch::IntegrationTest
  test '운영 환경에서 머리말 바로 아래에 광고가 나온다' do
    in_env('production') { get '/' }
    assert_response :success
    assert_select 'head script[src=?]', 'https://pagead2.googlesyndication.com/pagead/js/adsbygoogle.js?client=ca-pub-5400903051441488', 1
    assert_select 'header + #sl_ad[data-controller=adsense] + #mom', 1
    assert_match(/data-ad-client="ca-pub-5400903051441488"\s+data-ad-slot="8412654331"/, response.body)
    assert_select '.ad-placeholder', 0
    assert_no_match(/coupang/i, response.body)
  end

  test '로그인·가입·비밀번호 화면에는 운영 환경에서도 광고가 나오지 않는다' do
    %w[/users/login /users/new /users/password/new].each do |path|
      in_env('production') { get path }
      assert_response :success
      assert_select '#sl_ad', 0
      assert_no_match(/googlesyndication/, response.body)
    end
  end

  test '개발 환경에서는 자리만 나온다' do
    in_env('development') { get '/' }
    assert_select 'header + #sl_ad .ad-placeholder', 1
    assert_no_match(/googlesyndication/, response.body)
  end

  private

  def in_env(name)
    original = Rails.env
    Rails.env = name
    yield
  ensure
    Rails.env = original
  end
end
