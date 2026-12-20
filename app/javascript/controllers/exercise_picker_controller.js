import { Controller } from "@hotwired/stimulus"

// Picking an exercise fills in sets, reps and unit with what it was last used for (or 3 × 12 reps).
export default class extends Controller {
  choose(event) {
    const { sets, reps, unit, perSide } = event.target.dataset
    this.#set("sets", sets)
    this.#set("reps", reps)
    this.#set("rep_unit", unit)
    const box = this.element.querySelector('input[type="checkbox"][name="routine_exercise[per_side]"]')
    if (box) box.checked = perSide === "1"
  }

  #set(name, value) {
    const input = this.element.querySelector(`[name="routine_exercise[${name}]"]`)
    if (input && value) input.value = value
  }
}
