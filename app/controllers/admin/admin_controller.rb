class Admin::AdminController < ApplicationController
    # 화면 제목(@controller_name)은 set_locale 로 언어를 정한 뒤에 번역한다
    before_action :set_titles
    #load_and_authorize_resource except: [:create]
    load_and_authorize_resource
    helper_method :current_admin

    def current_admin
      admin = current_user&.admin
      admin if admin&.enable?
    end

    def current_ability
        @current_ability ||= AdminAbility.new(current_admin)
    end

    rescue_from CanCan::AccessDenied do |_exception|
        if user_signed_in?
            render file: "#{Rails.root}/public/403.html", status: 403, layout: false
        else
            # 데모이면 관리자 계정이 채워진 로그인 화면을 연다
            redirect_to new_user_session_path(demo: ('admin' if DemoHelper.demo?))
        end
    end

    def set_titles
    end

    def layout
        if params[:no_layout]
            false
        else
            if params[:popup]
                'admin/popup'
            else
                'admin/application'
            end
        end
    end
end
