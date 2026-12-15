require 'test_helper'
require 'rack/test'

# 카카오 서버만 가짜로 두고 로그인 요청부터 콜백까지 확인한다.
class KakaoStrategyTest < ActiveSupport::TestCase
  include Rack::Test::Methods

  def app
    test = self
    Rack::Builder.new do
      use Rack::Session::Cookie, secret: 'x' * 64
      use OmniAuth::Strategies::Kakao, 'key', 'secret', client_options: {
        connection_build: ->(builder) { builder.request :url_encoded; builder.adapter(:test) { |stub| test.stub_kakao(stub) } }
      }
      run ->(env) { [200, {}, [env['omniauth.auth'].slice('provider', 'uid', 'info').to_json]] }
    end
  end

  def stub_kakao(stub)
    json = { 'Content-Type' => 'application/json' }
    stub.post('https://kauth.kakao.com/oauth/token') do |env|
      @token_request = Rack::Utils.parse_query(env.body)
      [200, json, { access_token: 't', token_type: 'bearer', expires_in: 100 }.to_json]
    end
    stub.get('https://kapi.kakao.com/v2/user/me') do |env|
      @authorization = env.request_headers['Authorization']
      [200, json, { id: 123, kakao_account: @account }.to_json]
    end
  end

  setup do
    @validation = OmniAuth.config.request_validation_phase
    OmniAuth.config.request_validation_phase = nil
  end

  teardown { OmniAuth.config.request_validation_phase = @validation }

  test 'returns id, nickname and verified email' do
    auth = log_in_with('email' => 'k@example.com', 'is_email_valid' => true, 'is_email_verified' => true, 'profile' => { 'nickname' => '라이언' })

    assert_equal ['kakao', '123'], auth.values_at('provider', 'uid')
    assert_equal ['라이언', 'k@example.com'], auth['info'].values_at('name', 'email')
    assert_equal ['key', 'secret', 'authorization_code', 'http://example.org/users/auth/kakao/callback'],
                 @token_request.values_at('client_id', 'client_secret', 'grant_type', 'redirect_uri')
    assert_equal 'Bearer t', @authorization
  end

  test 'unverified email and missing account are ignored' do
    assert_nil log_in_with('email' => 'k@example.com', 'is_email_valid' => true, 'is_email_verified' => false)['info']['email']
    assert_equal '123', log_in_with(nil)['uid']
  end

  private

  def log_in_with(account)
    @account = account
    post '/users/auth/kakao'
    location = URI(last_response.location)
    assert_equal 'kauth.kakao.com/oauth/authorize', location.host + location.path
    get '/users/auth/kakao/callback', code: 'c', state: Rack::Utils.parse_query(location.query)['state']
    JSON.parse(last_response.body)
  end
end
