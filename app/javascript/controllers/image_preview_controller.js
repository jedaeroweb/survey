import { Controller } from "@hotwired/stimulus"

// 파일 선택 시 이미지 미리보기
export default class extends Controller {
    static targets = ["input", "image", "placeholder"]

    preview() {
        const file = this.inputTarget.files[0]
        if (!file || !file.type.startsWith("image/")) return

        if (this.objectUrl) URL.revokeObjectURL(this.objectUrl)
        this.objectUrl = URL.createObjectURL(file)

        this.imageTarget.src = this.objectUrl
        this.imageTarget.classList.remove("d-none")
        if (this.hasPlaceholderTarget) this.placeholderTarget.classList.add("d-none")
    }

    disconnect() {
        if (this.objectUrl) URL.revokeObjectURL(this.objectUrl)
    }
}
