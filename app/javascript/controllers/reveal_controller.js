import { Controller } from "@hotwired/stimulus"

// 버튼 클릭 시 content 타겟을 보여주고 hide 타겟을 숨김 (예: "SNS계정 없음" → 일반 로그인 폼)
export default class extends Controller {
  static targets = ["content", "hide"]

  show(event) {
    event.preventDefault()
    this.contentTargets.forEach((el) => (el.style.display = ""))
    this.hideTargets.forEach((el) => (el.style.display = "none"))
  }
}
