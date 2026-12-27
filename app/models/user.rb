class User < ApplicationRecord
    acts_as_voter
    # SNS 로만 가입한 회원은 비밀번호가 없으므로 기본 검증 대신 아래에서 직접 검증한다
    has_secure_password validations: false
    include LegacyPepperPassword

    # JSON으로 내보내면 안 되는 컬럼
    PRIVATE_ATTRIBUTES = %w[password_digest sign_in_count current_sign_in_at last_sign_in_at current_sign_in_ip last_sign_in_ip].freeze

    attr_accessor :current_password
    normalizes :email, with: ->(email) { email.strip.downcase.presence }

    validates_presence_of :name
    validates_presence_of :email, :password_digest, unless: :sns_only?
    validates_uniqueness_of :email, allow_nil: true
    validates_length_of :email, maximum: 60, allow_nil: true
    validates_format_of :email, with: URI::MailTo::EMAIL_REGEXP, allow_blank: true
    validates_length_of :name, within: 1..60, allow_blank: false
    validates :password, length: { minimum: 6 }, confirmation: true, allow_blank: true
    validate { errors.add(:password, :password_too_long) if password.to_s.bytesize > ActiveModel::SecurePassword::MAX_PASSWORD_LENGTH_ALLOWED }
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
    belongs_to :education, optional: true
    belongs_to :live_type, optional: true
    has_many :users_families
    has_many :families, :through=>:users_families

    accepts_nested_attributes_for :families, :allow_destroy => true, reject_if: :reject_families
    accepts_nested_attributes_for :user_picture, allow_destroy: true, update_only: true, reject_if: :reject_user_picture

    # SNS 로 처음 로그인한 사람을 바로 회원으로 만든다. SNS 가 알려주지 않은 정보는 비워 둔다
    def self.create_from_oauth!(auth)
      info = auth.info
      email = info.email.to_s.strip
      email = nil unless email.length <= 60 && email.match?(URI::MailTo::EMAIL_REGEXP)
      # info.name 은 이름이 없으면 이메일 주소를 그대로 돌려주므로 쓰지 않는다
      name = [info['name'], info['nickname'], email&.split('@')&.first, I18n.t('auth.oauth.default_name')].find(&:present?)

      user = new(name: name.to_s.strip.first(60), email: email)
      user.user_authentications.build(uid: auth.uid.to_s, authentication_provider: AuthenticationProvider.find_or_create_by!(name: auth.provider))
      user.tap(&:save!)
    end

    # 비밀번호 없이 SNS 로만 로그인하는 회원
    def sns_only?
      password_digest.blank? && user_authentications.any?
    end

    # 체험용 회원 (DEMO=true). 버튼만 누르면 로그인되므로 관리자 계정은 절대 돌려주지 않는다.
    def self.demo
      email = DemoHelper.demo_account(:user, :login)
      user = find_by(email: email) if email
      user if user && user.user_admin.nil?
    end

    # 비밀번호가 로그인 폼에 공개된 계정인지. 권한을 검사할 때는 바꿀 값이 이미 대입되어 있으므로 저장된 이메일로 본다.
    def demo?
      %i[user admin].any? { |type| DemoHelper.demo_account(type, :login)&.strip&.downcase == email_in_database } if email_in_database
    end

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
