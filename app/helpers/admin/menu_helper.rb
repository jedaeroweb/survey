module Admin::MenuHelper
  # 사이드바(구역)와 상단 탭(구역 안의 메뉴)이 함께 쓰는 관리자 메뉴. 볼 권한이 있는 것만 남긴다.
  ADMIN_MENUS = [
    { label: :menu_user, icon: 'group', items: [
      { controller: 'users', label: :submenu_user, model: 'User' },
      { controller: 'operators', label: :submenu_operator, model: 'Operator' },
      { controller: 'family_categories', label: :submenu_family_category, model: 'FamilyCategory' },
      { controller: 'families', label: :submenu_family, model: 'Family' },
      { controller: 'educations', label: :submenu_education, model: 'Education' },
      { controller: 'live_types', label: :submenu_live_type, model: 'LiveType' }
    ] },
    { label: :menu_question, icon: 'assignment', items: [
      { controller: 'question_categories', label: :submenu_question_category, model: 'QuestionCategory' },
      { controller: 'questions', label: :submenu_question, model: 'Question' },
      { controller: 'answers', label: :submenu_answer, model: 'Answer' },
      { controller: 'sub_questions', label: :submenu_sub_question, model: 'SubQuestion' },
      { controller: 'sub_answers', label: :submenu_sub_answer, model: 'SubAnswer' }
    ] },
    { label: :menu_users_question, icon: 'assessment', items: [
      { controller: 'users_questions', label: :submenu_users_question, model: 'UsersQuestion' },
      { controller: 'users_questions_answers', label: :submenu_users_questions_answer, model: 'UsersQuestionsAnswer' }
    ] }
  ].freeze

  def admin_menus
    @admin_menus ||= ADMIN_MENUS.filter_map do |menu|
      items = menu[:items].select { |item| can?(:read, item[:model].constantize) }
      menu.merge(items: items) if items.any?
    end
  end

  def current_admin_menu
    admin_menus.find { |menu| menu[:items].any? { |item| current_admin_item?(item) } }
  end

  def current_admin_item?(item)
    controller_path == "admin/#{item[:controller]}"
  end

  def admin_item_path(item)
    url_for(controller: "/admin/#{item[:controller]}", action: :index, only_path: true)
  end
end
