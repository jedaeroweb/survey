import { Controller } from "@hotwired/stimulus"

// 관리자 목록의 "보임" 스위치. 바꾸는 즉시 서버에 저장하고, 실패하면 원래대로 돌린다.
export default class extends Controller {
  static targets = ["input", "label"]
  static values = { url: String, shown: String, hidden: String, error: String }

  async toggle() {
    const input = this.inputTarget
    const enable = input.checked
    input.disabled = true
    try {
      const token = document.querySelector('meta[name="csrf-token"]')?.content
      const response = await fetch(this.urlValue, {
        method: "PATCH",
        headers: { "Content-Type": "application/json", "Accept": "application/json", "X-CSRF-Token": token },
        body: JSON.stringify({ enable })
      })
      if (!response.ok) throw new Error(`HTTP ${response.status}`)
      const data = await response.json()
      this.render(data.enable)
    } catch (error) {
      this.render(!enable)
      alert(this.errorValue)
    } finally {
      input.disabled = false
    }
  }

  render(enable) {
    this.inputTarget.checked = enable
    this.labelTarget.textContent = enable ? this.shownValue : this.hiddenValue
  }
}
