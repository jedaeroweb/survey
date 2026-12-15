class Admin::AdminController < ApplicationController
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
            redirect_to new_user_session_path
        end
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
