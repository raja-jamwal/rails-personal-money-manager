# frozen_string_literal: true

# MCP Prompt for guiding AI to record an income transaction
# Explains double-entry bookkeeping for income recording
class RecordIncomePrompt < ApplicationPrompt
  prompt_name "record_income"
  description "Guide for recording an income transaction with proper double-entry bookkeeping"

  arguments do
    argument :amount, type: "number", description: "Amount in rupees", required: true
    argument :source, type: "string", description: "Source of income (e.g., Salary, Freelance)", required: true
    argument :deposit_account, type: "string", description: "Account where income is deposited (e.g., HDFC Bank)", required: true
  end

  def render(amount:, source:, deposit_account:)
    amount_paise = (amount.to_f * 100).to_i

    <<~PROMPT
      To record income of #{amount} rupees from #{source} deposited to #{deposit_account}:

      ## Understanding Double-Entry Bookkeeping for Income

      In double-entry accounting, income transactions work as follows:
      - The asset account (bank/cash) is DEBITED (increases your balance)
      - The income account is CREDITED (increases the income total)

      Note: In accounting, income accounts have a CREDIT normal balance, so crediting them increases income.

      ## Steps to Record This Income

      ### Step 1: Identify the Income Account
      First, use the `list_accounts` tool to find the income account for "#{source}":
      ```
      list_accounts(type: "Income")
      ```

      Look for an account matching "#{source}" or create one if needed:
      ```
      create_account(
        name: "#{source}",
        type: "Income",
        description: "Income from #{source}"
      )
      ```

      ### Step 2: Identify the Deposit Account
      Find the account where the money is deposited:
      ```
      list_accounts(type: "Asset")
      ```

      Look for "#{deposit_account}" in the results.

      ### Step 3: Create the Transaction
      Use the `create_transaction` tool with balanced entries:

      ```
      create_transaction(
        date: "#{Date.today}",
        description: "#{source} income",
        entries: [
          {
            account_id: <deposit_account_id>,
            amount: #{amount_paise},
            entry_type: "debit"
          },
          {
            account_id: <income_account_id>,
            amount: #{amount_paise},
            entry_type: "credit"
          }
        ]
      )
      ```

      ## Important Notes

      - **Amounts are in paise**: #{amount} rupees = #{amount_paise} paise
      - **Entries must balance**: Total debits must equal total credits
      - **Asset accounts are debited**: This increases your bank/cash balance
      - **Income accounts are credited**: This records the income (income has credit normal balance)

      ## Example: #{amount} rupees from #{source} to #{deposit_account}

      If depositing salary (Income account ID: 4) to HDFC Bank (Asset account ID: 1):
      ```
      create_transaction(
        date: "#{Date.today}",
        description: "#{source} income",
        entries: [
          { account_id: 1, amount: #{amount_paise}, entry_type: "debit" },
          { account_id: 4, amount: #{amount_paise}, entry_type: "credit" }
        ]
      )
      ```

      ## Reference Number (Optional)

      For salary or regular income, you may want to add a reference number:
      ```
      create_transaction(
        date: "#{Date.today}",
        description: "#{source} income",
        reference_number: "SAL-#{Date.today.strftime('%Y%m')}",
        entries: [...]
      )
      ```
    PROMPT
  end
end
