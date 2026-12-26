import { Controller } from "@hotwired/stimulus"

const WEEK = 7 * 24 * 60 * 60 * 1000

// Shows only the fields that apply, and previews how many events a repeat creates.
// The Event model does the real validation.
export default class extends Controller {
  static targets = ["allDay", "date", "time", "timeField", "repeat", "until", "untilField", "preview"]
  static values = { max: Number }

  connect() {
    this.refresh()
  }

  refresh() {
    this.toggle(this.timeFieldTarget, this.timeTarget, !this.allDayTarget.checked)
    if (!this.hasRepeatTarget) return

    this.toggle(this.untilFieldTarget, this.untilTarget, this.repeatTarget.checked)
    this.untilTarget.min = this.dateTarget.value
    this.previewTarget.textContent = this.previewText()
  }

  toggle(field, input, visible) {
    field.hidden = !visible
    input.required = visible
  }

  previewText() {
    const start = this.dateTarget.valueAsNumber
    const until = this.untilTarget.valueAsNumber
    if (!this.repeatTarget.checked || isNaN(start) || isNaN(until) || until < start) return ""

    const count = Math.floor((until - start) / WEEK) + 1
    if (count > this.maxValue) return `More than ${this.maxValue} events. Pick an earlier date.`
    return `Creates ${count} ${count === 1 ? "event" : "events"}.`
  }
}
