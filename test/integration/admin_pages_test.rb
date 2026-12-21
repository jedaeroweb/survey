require 'test_helper'
require 'support_data'

class AdminPagesTest < ActionDispatch::IntegrationTest
  include SupportData

  RESOURCES = %w[users operators family_categories families educations live_types question_categories questions
                 answers sub_questions sub_answers users_questions users_questions_answers].freeze

  setup do
    create_base_data
    log_in create_admin('admin@example.com', 'super_administrator')
  end

  test 'every admin menu renders its list and form in the shared layout' do
    get admin_path
    assert_response :success
    assert_select '.stat-card', RESOURCES.size

    RESOURCES.each do |name|
      get "/admin/#{name}"
      assert_response :success, name
      assert_select '.admin-topbar .nav-link.active[href=?]', "/admin/#{name}"
      assert_select '.admin-sidebar .nav-link.active', 1
      get "/admin/#{name}/new"
      assert_response :success, name
      assert_select '.admin-content form'
    end
  end

  test 'show and edit render, and delete returns to its own list' do
    get admin_live_type_path(@live_type)
    assert_select '.card dl dd', text: 'l'
    get edit_admin_live_type_path(@live_type)
    assert_response :success

    unused = LiveType.create!(title: 'unused', enable: true)
    delete admin_live_type_path(unused)
    assert_response :see_other
    assert_redirected_to admin_live_types_path
  end

  test 'row delete works for others but not for the current user' do
    other = create_user('other@example.com')
    me = User.find_by!(email: 'admin@example.com')

    get admin_users_path
    assert_select "a[data-turbo-method=delete][href='#{admin_user_path(other)}']", 1
    assert_select "a[data-turbo-method=delete][href='#{admin_user_path(me)}']", 0

    delete admin_user_path(me)
    assert_redirected_to admin_users_path
    assert_equal I18n.t('auth.operators.cannot_delete_self'), flash[:alert]
    assert User.exists?(me.id)

    delete admin_user_path(other)
    assert_response :see_other
    assert_not User.exists?(other.id)
  end

  test 'bulk delete removes only the chosen users and never the current one' do
    first, second, kept = %w[a b c].map { |name| create_user("#{name}@example.com") }
    me = User.find_by!(email: 'admin@example.com')

    get admin_users_path
    assert_select 'input[name="user_ids[]"][form=multi_delete_form]', 3
    assert_select "input[name='user_ids[]'][value='#{me.id}']", 0

    delete destroy_multiple_admin_users_path
    assert_equal I18n.t(:not_submit_user_id, raise: true), flash[:alert]

    delete destroy_multiple_admin_users_path, params: { user_ids: [first.id, me.id] }
    assert_redirected_to admin_users_path
    assert User.exists?(first.id) && User.exists?(me.id)

    delete destroy_multiple_admin_users_path, params: { user_ids: [first.id, second.id] }
    assert_response :see_other
    assert_equal [me.id, kept.id].sort, User.ids.sort
  end

  test 'profile opened from the admin header stays in the admin layout' do
    get admin_path
    assert_select ".admin-topbar a[href='#{edit_admin_profile_path}']"

    get edit_admin_profile_path
    assert_select '.admin-sidebar'
    assert_select "form[action='#{admin_profile_path}']"

    patch admin_profile_path, params: { user: { password: 'changed1', password_confirmation: 'changed1', current_password: 'wrong' } }
    assert_response :unprocessable_entity
    assert_select '.admin-sidebar'

    patch admin_profile_path, params: { user: { password: 'changed1', password_confirmation: 'changed1', current_password: PASSWORD } }
    assert_redirected_to edit_admin_profile_path
    assert User.find_by!(email: 'admin@example.com').authenticate('changed1')
  end

  test 'users/edit keeps the site layout, and ordinary users cannot open the admin profile' do
    get edit_user_registration_path
    assert_select '.site-footer'
    assert_select '.admin-sidebar', 0

    delete destroy_user_session_path
    get edit_admin_profile_path
    assert_redirected_to new_user_session_path

    log_in create_user('plain@example.com')
    get edit_admin_profile_path
    assert_response :forbidden
  end

  test 'enable switch saves from the list' do
    get admin_live_types_path
    assert_select "input[role=switch][checked]", 1
    [false, true].each do |enable|
      patch toggle_enable_admin_live_type_path(@live_type), params: { enable: enable }, as: :json
      assert_response :success
      assert_equal enable, response.parsed_body['enable']
      assert_equal enable, @live_type.reload.enable
    end
  end

  test 'enable switch respects permissions and never disables the current operator' do
    me = User.find_by!(email: 'admin@example.com').admin
    get admin_operators_path
    assert_select 'input[role=switch][disabled]', 1
    patch toggle_enable_admin_operator_path(me), params: { enable: false }, as: :json
    assert_response :forbidden
    assert me.reload.enable

    delete destroy_user_session_path
    log_in create_admin('sub@example.com', 'sub_administrator')
    patch toggle_enable_admin_operator_path(me), params: { enable: false }, as: :json
    assert_response :forbidden
    patch toggle_enable_admin_user_path(me.user), params: { enable: false }, as: :json
    assert_response :forbidden
    assert me.reload.enable && me.user.reload.enable
  end
end
