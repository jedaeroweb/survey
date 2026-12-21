import { Controller } from "@hotwired/stimulus"

// 선택한 답변에 딸린 추가 입력(하위 질문, 직접 입력)만 보여준다.
// 숨긴 fieldset은 disabled로 두어 값이 함께 전송되지 않게 한다.
export default class extends Controller {
    static targets = ["item"]

    connect() {
        this.update()
    }

    update() {
        this.itemTargets.forEach((item) => {
            const choice = item.querySelector(":scope > label > input")
            item.querySelectorAll(":scope > fieldset").forEach((panel) => {
                panel.hidden = !choice.checked
                panel.disabled = !choice.checked
            })
        })
    }
}
