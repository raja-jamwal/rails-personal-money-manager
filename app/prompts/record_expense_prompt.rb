# frozen_string_literal: true

# MCP Prompt for guiding AI to record an expense transaction
# Explains double-entry bookkeeping for expense recording
class RecordExpensePrompt < ApplicationPrompt
  prompt_name "record_expense"
  description "Guide for recording an expense transaction with proper double-entry bookkeeping"

  arguments do
    argument :amount, type: "number", description: "Amount in rupees", required: true
    argument :vendor, type: "string", description: "Vendor or payee name", required: true
    argument :category, type: "string", description: "Expense category (e.g., Groceries, Dining Out)", required: false
  end

  def render(amount:, vendor:, category: nil)
    amount_paise = (amount.to_f * 100).to_i
    category_text = category || "the appropriate expense category"

    <<~PROMPT
      To record an expense of #{amount} rupees to #{vendor}:

      ## Understanding Double-Entry Bookkeeping for Expenses

      In double-entry accounting, every transaction affects at least two accounts:
      - One account is DEBITED (increases for expenses)
      - One account is CREDITED (decreases for assets like bank/cash)

      For an expense, we:
      1. DEBIT the expense account (increases the expense)
      2. CREDIT the payment source account (decreases your cash/bank balance)

      ## Steps to Record This Expense

      ### Step 1: Identify the Expense Account
      First, use the `list_accounts` tool to find the expense account for #{category_text}:
      ```
      list_accounts(type: "Expense")
      ```

      Look for an account matching "#{category_text}" or create one if needed using `create_account`.

      ### Step 2: Identify the Payment Source
      Determine which account you paid from (bank, cash, credit card):
      ```
      list_accounts(type: "Asset")
      ```
      or
      ```
      list_accounts(type: "Liability")
      ```
      for credit card payments.

      ### Step 3: Create the Transaction
      Use the `create_transaction` tool with balanced entries:

      ```
      create_transaction(
        date: "#{Date.today}",
        description: "#{vendor}",
        entries: [
          {
            account_id: <expense_account_id>,
            amount: #{amount_paise},
            entry_type: "debit"
          },
          {
            account_id: <payment_source_account_id>,
            amount: #{amount_paise},
            entry_type: "credit"
          }
        ]
      )
      ```

      ## Important Notes

      - **Amounts are in paise**: #{amount} rupees = #{amount_paise} paise
      - **Entries must balance**: Total debits must equal total credits
      - **Expense accounts are debited**: This increases the expense total
      - **Asset accounts are credited**: This decreases your available balance
      - **Credit card payments**: Credit the liability account (credit cards are liabilities)

      ## Example: #{amount} rupees to #{vendor}

      If paying from HDFC Bank Account (ID: 1) for Groceries (ID: 5):
      ```
      create_transaction(
        date: "#{Date.today}",
        description: "#{vendor}",
        entries: [
          { account_id: 5, amount: #{amount_paise}, entry_type: "debit" },
          { account_id: 1, amount: #{amount_paise}, entry_type: "credit" }
        ]
      )
      ```
    PROMPT
  end
end
