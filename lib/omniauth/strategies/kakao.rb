require 'omniauth-oauth2'

module OmniAuth
  module Strategies
    # 카카오 로그인 (https://developers.kakao.com/docs/latest/ko/kakaologin/rest-api)
    class Kakao < OmniAuth::Strategies::OAuth2
      option :name, 'kakao'

      option :client_options, {
        site: 'https://kapi.kakao.com',
        authorize_url: 'https://kauth.kakao.com/oauth/authorize',
        token_url: 'https://kauth.kakao.com/oauth/token',
        auth_scheme: :request_body
      }

      uid { raw_info['id'].to_s }

      info do
        { 'name' => account['name'] || account.dig('profile', 'nickname'), 'email' => verified_email }
      end

      extra { { 'raw_info' => raw_info } }

      def raw_info
        @raw_info ||= access_token.get('/v2/user/me').parsed
      end

      # 카카오에 등록한 Redirect URI와 똑같아야 하므로 쿼리 문자열을 붙이지 않는다.
      def callback_url
        full_host + script_name + callback_path
      end

      private

      def account
        raw_info['kakao_account'] || {}
      end

      def verified_email
        account['email'] if account['is_email_valid'] && account['is_email_verified']
      end
    end
  end
end
