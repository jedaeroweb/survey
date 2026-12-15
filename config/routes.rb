Rails.application.routes.draw do
    root :to => 'home#index'

    # 인증 (Rails 기본 인증)
    scope '/users', module: 'users' do
      get    'login',  to: 'sessions#new',     as: :new_user_session
      post   'login',  to: 'sessions#create',  as: :user_session
      delete 'logout', to: 'sessions#destroy', as: :destroy_user_session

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


    # 관리자
    namespace :admin do
      get '/' => 'admin_home#index'

      resources :question_categories
      resources :questions
      resources :answers
      resources :sub_questions
      resources :sub_answers
      resources :users_questions
      resources :users_questions_answers
      resources :operators
      resources :family_categories
      resources :families
      resources :educations
      resources :live_types
      resources :users do
        collection do
          delete 'destroy_multiple'
          post 'export_excel'
        end
      end
    end
end
