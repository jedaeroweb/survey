class Admin < ApplicationRecord
  has_one :admin_picture, -> { order id: :desc }, dependent: :destroy
  has_one :role_admin
  has_one :role, through: :role_admin
  has_many :role_admins, dependent: :destroy
  has_many :roles, through: :role_admins
  has_one :user_admin, dependent: :destroy
  has_one :user, through: :user_admin
  has_many :admin_login_log, dependent: :destroy
  has_many :admin_contents, dependent: :destroy

  # 이름과 지점은 연결된 회원의 것을 쓴다.
  delegate :name, :branch, :branch_id, to: :user, allow_nil: true

  accepts_nested_attributes_for :role_admin, :allow_destroy => true
  accepts_nested_attributes_for :admin_picture, :allow_destroy => true
  accepts_nested_attributes_for :admin_contents, :allow_destroy => true

  # 역할이 여러 개면 그중 하나라도 맞으면 된다.
  def role?(role)
    roles.any? { |r| r.role == role.to_s }
  end

  def serializable_hash(options = nil)
    options = options.to_h.symbolize_keys
    super(options.merge(methods: Array(options[:methods]) | [:name, :branch_id]))
  end

  # 목록에 보여줄 대표 역할 (번호가 작을수록 높은 권한)
  def main_role
    roles.min_by(&:id)
  end
end
