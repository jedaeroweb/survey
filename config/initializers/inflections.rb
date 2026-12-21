# Be sure to restart your server when you modify this file.

# Add new inflection rules using the following format. Inflections
# are locale specific, and you may define rules for as many different
# locales as you wish. All of these examples are active by default:
# ActiveSupport::Inflector.inflections(:en) do |inflect|
#   inflect.plural /^(ox)$/i, '\1en'
#   inflect.singular /^(ox)en/i, '\1'
#   inflect.irregular 'person', 'people'
# end

# These inflection rules are supported but not enabled by default:
# ActiveSupport::Inflector.inflections(:en) do |inflect|
#   inflect.acronym 'RESTful'
# end

# globalize가 덮어쓴 instance_or_fallback은 :en 규칙을 찾지 못하면 대체 언어(:ko)의 빈 규칙을 쓴다.
# 그러면 화면에서 pluralize를 한 번 쓴 뒤로 'users'.singularize 같은 변환이 서버 전체에서 깨지므로, :en은 항상 영어 규칙을 쓴다.
module EnglishInflections
  def instance_or_fallback(locale)
    locale == :en ? instance(:en) : super
  end
end
ActiveSupport::Inflector::Inflections.singleton_class.prepend(EnglishInflections)
