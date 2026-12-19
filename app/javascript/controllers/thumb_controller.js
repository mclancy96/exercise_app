import { Controller } from "@hotwired/stimulus"

// Exercise pictures are links to other sites. When one doesn't load (offline, or the site moved it), show the
// same lettered placeholder as an exercise with no picture.
export default class extends Controller {
  // A picture that already failed before this controller attached never fires its error event again.
  connect() {
    if (this.element.complete && this.element.naturalWidth === 0) this.fail()
  }

  fail() {
    const holder = document.createElement("span")
    holder.className = `${this.element.className} thumb-empty`
    holder.setAttribute("aria-hidden", "true")
    holder.textContent = (this.element.dataset.letter || "·")
    this.element.replaceWith(holder)
  }
}
