Rails.application.routes.draw do
    # DEMO=true 이면 서비스 안내 화면이 첫 화면이고, 아니면 설문 목록이 첫 화면이다
    constraints(->(_request) { DemoHelper.demo? }) do
      get '/', to: 'home#index', as: :demo_home
      resources :faqs, only: [:index]
      resource :manual, only: [:show]

      # 가입 없이 체험하기
      post 'demo', to: 'demo_sessions#create', as: :demo_session
    end

    # 인증 (Rails 기본 인증)
    scope '/users', module: 'users' do
      get    'login',  to: 'sessions#new',     as: :new_user_session
      post   'login',  to: 'sessions#create',  as: :user_session
      delete 'logout', to: 'sessions#destroy', as: :destroy_user_session

      # 키를 설정한 서비스는 OmniAuth 미들웨어가 먼저 처리하므로, 설정하지 않은 서비스만 여기로 온다
      post 'auth/:provider', to: 'omniauth_callbacks#passthru', as: :user_omniauth_authorize,
                             constraints: { provider: /kakao|naver|google_oauth2|facebook|twitter|github|apple/ }
      match 'auth/:provider/callback', to: 'omniauth_callbacks#create', via: [:get, :post]

      resource :password, only: [:new, :create, :edit, :update], as: :user_password

      get 'new',  to: 'registrations#new',  as: :new_user_registration
      get 'edit', to: 'registrations#edit', as: :edit_user_registration
    end
    resource :user_registration, path: 'users', controller: 'users/registrations', only: [:create, :update, :destroy]

    get '/login', to: 'users/sessions#new'
    get '/users/complete', :to =>  'users#complete'
    get '/questions/complete', :to =>  'questions#complete'


    # 생성·수정·삭제는 관리자 화면에서만 한다.
    resources :question_categories, only: [:index, :show]
    resources :questions, only: [:index, :show]
    resources :users_questions, only: [:new, :create, :edit, :update]

    resources :surveys, only: [:index, :show] do
      member do
        put 'like', to: 'surveys#upvote'
      end
    end
    # surveys 보다 뒤에 두어야 설문 목록의 언어 전환 링크가 "/" 가 아니라 /surveys 로 만들어진다 (DEMO=true 이면 "/" 는 안내 화면)
    root to: 'surveys#index'


    # 관리자
    namespace :admin do
      concern(:enable_toggle) { patch :toggle_enable, on: :member }

      get '/' => 'admin_home#index'

      resource :profile, only: [:show, :edit, :update]

      resources :question_categories, concerns: :enable_toggle
      resources :questions, concerns: :enable_toggle
      resources :answers, concerns: :enable_toggle
      resources :sub_questions, concerns: :enable_toggle
      resources :sub_answers, concerns: :enable_toggle
      resources :users_questions
      resources :users_questions_answers
      resources :operators, concerns: :enable_toggle
      resources :family_categories, concerns: :enable_toggle
      resources :families, concerns: :enable_toggle
      resources :educations, concerns: :enable_toggle
      resources :live_types, concerns: :enable_toggle
      resources :users, concerns: :enable_toggle do
        collection do
          delete 'destroy_multiple'
          post 'export_excel'
        end
      end
    end
end
