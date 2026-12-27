# 관리자 화면 안에서 보는 내 정보 수정
class Admin::ProfilesController < Admin::AdminController
  include AccountUpdating

  skip_load_and_authorize_resource
  before_action { authorize! :read, AdminHome }
  before_action { @user = current_user }
  # 여러 사람이 함께 쓰는 체험 계정은 수정할 수 없다
  before_action { redirect_to admin_path, alert: t('demo.protected') if @user.demo? }

  # 저장에 실패한 화면의 주소(/admin/profile)를 새로 열었을 때
  def show
    redirect_to edit_admin_profile_path
  end

  def edit; end

  def update
    if update_account(@user)
      redirect_to edit_admin_profile_path, notice: t('auth.registrations.updated'), status: :see_other
    else
      render :edit, status: :unprocessable_entity
    end
  end
end
