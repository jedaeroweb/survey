module ApplicationHelper
  SITE_LANGUAGES = [
    { code: 'ko',    label: '한국어' },
    { code: 'en',    label: 'English' },
    { code: 'ja',    label: '日本語' },
    { code: 'zh-CN', label: '简体中文' },
    { code: 'es',    label: 'Español' }
  ].freeze

  def site_languages
    SITE_LANGUAGES
  end

  def current_site_language
    SITE_LANGUAGES.find { |l| l[:code] == I18n.locale.to_s } || SITE_LANGUAGES.first
  end

  # 현재 페이지를 유지한 채 언어만 바꾸는 URL
  def switch_locale_url(code)
    url_for(request.query_parameters.symbolize_keys.except(:locale).merge(locale: code, only_path: true))
  end

  def flag_icon(lang)
    tag.span(class: "flag-icon flag-#{lang[:code]}", 'aria-hidden': true)
  end

  # Lucide 아이콘 (MIT). 필요한 것만 인라인 SVG로 둔다.
  LUCIDE_ICONS = {
    sun: '<circle cx="12" cy="12" r="4"/><path d="M12 2v2"/><path d="M12 20v2"/><path d="m4.93 4.93 1.41 1.41"/><path d="m17.66 17.66 1.41 1.41"/><path d="M2 12h2"/><path d="M20 12h2"/><path d="m6.34 17.66-1.41 1.41"/><path d="m19.07 4.93-1.41 1.41"/>',
    moon: '<path d="M12 3a6 6 0 0 0 9 9 9 9 0 1 1-9-9Z"/>',
    languages: '<path d="m5 8 6 6"/><path d="m4 14 6-6 2-3"/><path d="M2 5h12"/><path d="M7 2h1"/><path d="m22 22-5-10-5 10"/><path d="M14 18h6"/>',
    check: '<path d="M20 6 9 17l-5-5"/>',
    chevron_up: '<path d="m18 15-6-6-6 6"/>'
  }.freeze

  def lucide_icon(name, size: 18, css: nil)
    tag.svg(LUCIDE_ICONS.fetch(name).html_safe,
            xmlns: 'http://www.w3.org/2000/svg', width: size, height: size, viewBox: '0 0 24 24',
            fill: 'none', stroke: 'currentColor', 'stroke-width': 2, 'stroke-linecap': 'round',
            'stroke-linejoin': 'round', class: ['lucide-icon', css].compact.join(' '), 'aria-hidden': true)
  end


  def asset_data_uri path
    asset = (Rails.application.assets || ::Sprockets::Railtie.build_environment(Rails.application)).find_asset path

    throw "Could not find asset '#{path}'" if asset.nil?

    base64 = Base64.encode64(asset.to_s).gsub(/\s+/, "")
    "data:#{asset.content_type};base64,#{Rack::Utils.escape(base64)}"
  end

  def virtual_number(total,index)
    if params[:page].present?
      page=params[:page].to_i-1
    else
      page=0
    end

    if params[:per_page].present?
      per_page=params[:per_page].to_i
    else
      per_page=10
    end

    return total-(page*per_page)-index
  end

  def list_param(lparam)
    lparam[:controller]=nil
    lparam[:action]=nil
    lparam[:id]=nil

    return lparam
  end

  def match_factor_display(genotype,factor)
    if genotype.nil?
        return
    end

    if factor.nil?
      return
    end

    raw genotype.gsub('/','').gsub(factor,'<b class="red">'+factor+'</b>')
  end

  def hex_to_rgb input
    a = ( input.match /#(..?)(..?)(..?)/ )[1..3]
    a.map!{ |x| x + x } if input.size == 4
    "#{a[0].hex},#{a[1].hex},#{a[2].hex}"
  end

  def show_param(lparam)


    return lparam
  end

  def enableToString(enable,trans=true)
    if enable
      if trans
        return t(:enable)
      else
        return 'enable'
      end
    else
      if trans
        return t(:disable)
      else
        return 'disable'
      end
    end
  end

  def sexToString(sex,trans=true)
    return (trans ? t(:no_insert_data) : '') if sex.nil?

    if sex
      if trans
        return t(:male)
      else
        return 'male'
      end
    else
      if trans
        return t(:female)
      else
        return 'female'
      end
    end
  end

  def flagToString(flag,no_html=false)
    if(no_html)
      if flag
        return t(:flag_true)
      else
        return t(:flag_false)
      end
    else
      if flag
        return '<span class="flag_true">'+t(:flag_true)+'</span>'
      else
        return '<span class="flag_false">'+t(:flag_false)+'</span>'
      end
    end
  end

  def sameOrderToString(same_order,no_html=false)
    if(no_html)
      if same_order
        return t(:same_order_true)
      else
        return t(:same_order_false)
      end
    else
      if same_order
        return '<span class="flag_true">'+t(:same_order_true)+'</span>'
      else
        return '<span class="flag_false">'+t(:same_order_false)+'</span>'
      end
    end
  end

  def link_to_home
    link_to(t('support.menu.home'),root_path)
  end

  def actionNameChange(action_name)
    case action_name
    when 'index'
      return t(:action_index)
    when 'new'
      return t(:action_new)
    when 'edit'
      return t(:action_edit)
    when 'show'
      return t(:action_show)
    else
    end
  end

  def current_controller(aa)
    if aa.include?(params[:controller])
      return 'class="current"'
    end
  end

  def manage_width(model)
    if can?(:delete, model) && can?(:update, model)
      return 'style="width:170px;"'
    else
      return 'style="width:90px"'
    end
  end
end
