import { Controller } from "@hotwired/stimulus"

// Narrow a list as you type: every item carries data-text (lowercase); the rest are hidden.
export default class extends Controller {
  static targets = ["input", "item", "none"]

  apply() {
    const q = this.inputTarget.value.trim().toLowerCase()
    let shown = 0
    this.itemTargets.forEach((el) => {
      const match = !q || el.dataset.text.includes(q)
      el.hidden = !match
      if (match) shown += 1
    })
    if (this.hasNoneTarget) this.noneTarget.hidden = shown > 0
  }
}
