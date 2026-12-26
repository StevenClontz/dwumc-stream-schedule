import { Controller } from "@hotwired/stimulus"

// Copies the source field's value and says so on the button.
export default class extends Controller {
  static targets = ["source", "button"]

  async copy() {
    await navigator.clipboard.writeText(this.sourceTarget.value)
    const label = this.buttonTarget.textContent
    if (this.timeout) return
    this.buttonTarget.textContent = "Copied"
    this.timeout = setTimeout(() => {
      this.buttonTarget.textContent = label
      this.timeout = null
    }, 2000)
  }

  select() {
    this.sourceTarget.select()
  }
}
