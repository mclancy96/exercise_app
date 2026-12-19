import { Controller } from "@hotwired/stimulus"

const KEY = "exercise.theme"
const THEMES = ["system", "light", "dark"]

function current() {
  try { const t = localStorage.getItem(KEY); return THEMES.includes(t) ? t : "system" } catch (_) { return "system" }
}

function apply(pref) {
  const dark = pref === "dark" || (pref === "system" && window.matchMedia("(prefers-color-scheme: dark)").matches)
  document.documentElement.classList.toggle("dark", dark)
  document.documentElement.dataset.theme = pref
}

// The System / Light / Dark switch on the account page. The inline script in layouts/_theme.html.erb applies the
// saved choice before the first paint; this changes it.
export default class extends Controller {
  static targets = ["option"]

  connect() { this.paint() }

  choose(event) {
    const pref = event.currentTarget.dataset.theme
    try { localStorage.setItem(KEY, pref) } catch (_) {}
    apply(pref)
    this.paint()
  }

  paint() {
    const pref = current()
    this.optionTargets.forEach((b) => {
      const on = b.dataset.theme === pref
      b.classList.toggle("on", on)
      b.setAttribute("aria-pressed", String(on))
    })
  }
}
