class ApplicationController < ActionController::Base
  include Authentication

  layout :layout
  before_action :set_locale

  def get_next_question_id
    unless current_user.sex == false # 여성 전용 문항은 여성에게만 (성별을 입력하지 않았으면 제외)
      @question_category_female=QuestionCategory.where(:female_only=>true)
      not_answerd_questions=Question.where.not(:question_category_id=>@question_category_female.ids).where("questions.id NOT IN (?)", UsersQuestion.select(:question_id).where(:user_id=>current_user.id).map(&:question_id).uniq).order('questions.id asc')
    else
      not_answerd_questions=Question.where("questions.id NOT IN (?)", UsersQuestion.select(:question_id).where(:user_id=>current_user.id).map(&:question_id).uniq).order('questions.id asc')
    end

    if not_answerd_questions.count.zero?
      return false
    else
      return not_answerd_questions[0]
    end
  end

  def total_var
    unless current_user.sex == false # 여성 전용 문항은 여성에게만 (성별을 입력하지 않았으면 제외)
      @question_category_female=QuestionCategory.where(:female_only=>true)
      @total_question=Question.where(:enable=>true).where.not(:question_category_id=>@question_category_female.ids).count
    else
      @total_question=Question.where(:enable=>true).count
    end

    @total_answered=UsersQuestion.where(:user_id=>current_user.id).count
  end

  def current_ability
    @current_ability ||= UserAbility.new(current_user)
  end

  rescue_from CanCan::AccessDenied do |exception|
    redirect_to new_user_session_path, :notice => t(:login_first)
  end
  def set_locale
    locale = (params[:locale].presence || session[:locale].presence || I18n.default_locale).to_s
    locale = I18n.default_locale.to_s unless I18n.available_locales.map(&:to_s).include?(locale)

    I18n.locale = locale
    session[:locale] = locale
  end

  # 내부 링크에 locale 유지 (기본 언어는 URL에 붙이지 않음)
  def default_url_options(options = {})
    opts = options ? options.dup : {}
    opts[:locale] ||= I18n.locale.to_s if I18n.locale.to_s != I18n.default_locale.to_s
    opts
  end
  def layout
    if(params[:no_layout])
      return nil
    else
      return 'application'
    end
  end
end
