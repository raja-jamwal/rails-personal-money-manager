import { Controller } from "@hotwired/stimulus"

// Chart.js is loaded via CDN in the layout
// Using the global Chart object

export default class extends Controller {
  static targets = ["canvas"]
  static values = {
    type: String,
    data: Object,
    options: Object
  }

  connect() {
    this.chart = new Chart(this.canvasTarget, {
      type: this.typeValue,
      data: this.dataValue,
      options: this.mergeOptions()
    })
  }

  disconnect() {
    if (this.chart) {
      this.chart.destroy()
    }
  }

  mergeOptions() {
    const defaultOptions = {
      responsive: true,
      maintainAspectRatio: false,
      plugins: {
        legend: {
          position: 'bottom',
          labels: {
            padding: 20,
            usePointStyle: true
          }
        }
      }
    }
    return { ...defaultOptions, ...this.optionsValue }
  }
}
