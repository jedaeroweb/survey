class User < ApplicationRecord
    acts_as_voter
    has_secure_password
    include LegacyPepperPassword

    # JSON으로 내보내면 안 되는 컬럼
    PRIVATE_ATTRIBUTES = %w[password_digest sign_in_count current_sign_in_at last_sign_in_at current_sign_in_ip last_sign_in_ip].freeze

    attr_accessor :current_password
    normalizes :email, with: ->(email) { email.strip.downcase }

    validates_presence_of :email,:name,:birthday
    validates_uniqueness_of :email
    validates_format_of :email, with: URI::MailTo::EMAIL_REGEXP, allow_blank: true
    validates_length_of :name, within: 1..60, allow_blank: false
    validates :password, length: { minimum: 6 }, allow_blank: true
    has_many :sessions, dependent: :destroy
    has_many :user_authentications, dependent: :destroy
    before_validation(on: :create) { self.branch_id ||= Branch.minimum(:id) }
    belongs_to :branch
    # 회원을 지우면 이름 없는 관리자가 남지 않도록 관리자 권한도 지운다.
    before_destroy { admin&.destroy }
    has_one :user_admin, dependent: :destroy
    has_one :admin, through: :user_admin
    has_one :user_picture, -> { order id: :desc }, dependent: :destroy
    has_many :users_questions, :dependent=>:destroy
    has_many :questions, :through=>:users_questions
    has_one :user_data
    belongs_to :education
    belongs_to :live_type
    has_many :users_families
    has_many :families, :through=>:users_families

    accepts_nested_attributes_for :families, :allow_destroy => true, reject_if: :reject_families
    accepts_nested_attributes_for :user_picture, allow_destroy: true, update_only: true, reject_if: :reject_user_picture

    def serializable_hash(options = nil)
      options = options.to_h.symbolize_keys
      options[:except] = Array(options[:except]).map(&:to_s) | PRIVATE_ATTRIBUTES
      super(options)
    end

    def reject_user_picture(attributes)
      attributes[:picture].blank? && attributes[:picture_cache].blank?
    end

    # 체크를 해제한 가족은 새 항목이면 무시하고, 저장된 항목이면 지운다.
    def reject_families(attributes)
      return false if attributes[:family_category_id].to_i.positive?
      return true if attributes[:id].blank?

      attributes.delete(:family_category_id)
      attributes[:_destroy] = '1'
      false
    end
end
