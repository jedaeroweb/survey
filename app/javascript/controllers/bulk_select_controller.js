import { Controller } from "@hotwired/stimulus"

// 목록의 전체선택 체크박스와, 하나 이상 골랐을 때만 눌리는 일괄 처리 버튼
export default class extends Controller {
    static targets = ["all", "item", "submit"]

    connect() {
        this.update()
    }

    toggleAll(event) {
        this.itemTargets.forEach((item) => { item.checked = event.target.checked })
        this.update()
    }

    update() {
        const checked = this.itemTargets.filter((item) => item.checked).length
        const total = this.itemTargets.length

        this.allTargets.forEach((all) => {
            all.checked = total > 0 && checked === total
            all.indeterminate = checked > 0 && checked < total
            all.disabled = total === 0
        })
        this.submitTargets.forEach((submit) => { submit.disabled = checked === 0 })
    }
}
