import { Controller } from "@hotwired/stimulus"

// Controller for managing dynamic entry rows in transaction form
// Handles adding/removing entries and calculating running totals
export default class extends Controller {
  static targets = ["entries", "template", "totalDebits", "totalCredits", "balanceStatus"]

  connect() {
    this.index = this.entriesTarget.querySelectorAll(".entry-row").length
    this.updateTotals()
  }

  addEntry(event) {
    event.preventDefault()

    const template = this.templateTarget.innerHTML
    const newRow = template.replace(/NEW_RECORD/g, this.index++)

    this.entriesTarget.insertAdjacentHTML("beforeend", newRow)
    this.updateTotals()
  }

  removeEntry(event) {
    event.preventDefault()

    const row = event.target.closest(".entry-row")
    if (!row) return

    // If the entry is persisted (has an id), mark for destruction
    const destroyField = row.querySelector('input[name*="_destroy"]')
    if (destroyField) {
      destroyField.value = "1"
      row.classList.add("hidden")
    } else {
      // Remove the row entirely for new entries
      row.remove()
    }

    this.updateTotals()
  }

  updateTotals() {
    let totalDebits = 0
    let totalCredits = 0

    const entryRows = this.entriesTarget.querySelectorAll(".entry-row:not(.hidden)")

    entryRows.forEach(row => {
      const amountInput = row.querySelector('input[name*="[amount]"]')
      const entryTypeInputs = row.querySelectorAll('input[name*="[entry_type]"]')

      if (!amountInput) return

      // Parse amount - user enters in rupees, we convert to paise for display
      const amount = parseFloat(amountInput.value) || 0

      let entryType = null
      entryTypeInputs.forEach(input => {
        if (input.checked) {
          entryType = input.value
        }
      })

      if (entryType === "debit") {
        totalDebits += amount
      } else if (entryType === "credit") {
        totalCredits += amount
      }
    })

    // Update display
    this.totalDebitsTarget.textContent = this.formatCurrency(totalDebits)
    this.totalCreditsTarget.textContent = this.formatCurrency(totalCredits)

    // Update balance status
    const difference = Math.abs(totalDebits - totalCredits)
    const isBalanced = difference < 0.01 && totalDebits > 0

    if (isBalanced) {
      this.balanceStatusTarget.textContent = "Balanced"
      this.balanceStatusTarget.className = "text-green-600 font-semibold"
    } else if (totalDebits === 0 && totalCredits === 0) {
      this.balanceStatusTarget.textContent = "Enter amounts"
      this.balanceStatusTarget.className = "text-gray-500"
    } else {
      const diff = totalDebits - totalCredits
      if (diff > 0) {
        this.balanceStatusTarget.textContent = `Debits exceed by ${this.formatCurrency(diff)}`
      } else {
        this.balanceStatusTarget.textContent = `Credits exceed by ${this.formatCurrency(-diff)}`
      }
      this.balanceStatusTarget.className = "text-red-600 font-semibold"
    }
  }

  formatCurrency(amount) {
    return new Intl.NumberFormat('en-IN', {
      style: 'currency',
      currency: 'INR',
      minimumFractionDigits: 2
    }).format(amount)
  }

  // Validate before form submission
  validateBalance(event) {
    let totalDebits = 0
    let totalCredits = 0

    const entryRows = this.entriesTarget.querySelectorAll(".entry-row:not(.hidden)")

    entryRows.forEach(row => {
      const amountInput = row.querySelector('input[name*="[amount]"]')
      const entryTypeInputs = row.querySelectorAll('input[name*="[entry_type]"]')

      if (!amountInput) return

      const amount = parseFloat(amountInput.value) || 0

      let entryType = null
      entryTypeInputs.forEach(input => {
        if (input.checked) {
          entryType = input.value
        }
      })

      if (entryType === "debit") {
        totalDebits += amount
      } else if (entryType === "credit") {
        totalCredits += amount
      }
    })

    const difference = Math.abs(totalDebits - totalCredits)
    const isBalanced = difference < 0.01 && totalDebits > 0

    if (!isBalanced) {
      event.preventDefault()
      alert("Transaction must be balanced. Total debits must equal total credits.")
    }
  }
}
