import { Controller } from "@hotwired/stimulus"

// 화면이 열릴 때마다 빈 광고 칸을 새로 만들어 광고를 요청한다.
// Turbo 가 저장해 둔 화면(뒤로 가기)에는 이미 채워진 광고가 남아 있어 그대로 요청하면 오류가 난다
//
//   <div data-controller="adsense"><template data-adsense-target="template"><ins class="adsbygoogle"></ins></template></div>
export default class extends Controller {
  static targets = ["template"]

  connect() {
    if (document.documentElement.hasAttribute("data-turbo-preview")) return

    this.element.querySelectorAll("ins").forEach(ad => ad.remove())
    this.element.append(this.templateTarget.content.cloneNode(true))
    try {
      (window.adsbygoogle = window.adsbygoogle || []).push({})
    } catch (error) {
      console.warn("AdSense:", error.message)
    }
  }
}
