import { Controller } from "@hotwired/stimulus"

// Keeps the screen on during a workout so it doesn't lock between exercises. Silently does nothing where the
// browser doesn't support it.
export default class extends Controller {
  connect() {
    this.request()
    this.onVisible = () => { if (document.visibilityState === "visible") this.request() }
    document.addEventListener("visibilitychange", this.onVisible)
  }

  disconnect() {
    document.removeEventListener("visibilitychange", this.onVisible)
    this.lock?.release?.().catch(() => {})
  }

  async request() {
    try { this.lock = await navigator.wakeLock?.request("screen") } catch (_) { /* denied or unsupported */ }
  }
}
