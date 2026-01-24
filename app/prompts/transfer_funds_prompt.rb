# frozen_string_literal: true

# MCP Prompt for guiding AI to transfer funds between accounts
# Explains double-entry bookkeeping for transfers
class TransferFundsPrompt < ApplicationPrompt
  prompt_name "transfer_funds"
  description "Guide for transferring funds between accounts with proper double-entry bookkeeping"

  arguments do
    argument :amount, type: "number", description: "Amount to transfer in rupees", required: true
    argument :from_account, type: "string", description: "Source account name (e.g., HDFC Bank)", required: true
    argument :to_account, type: "string", description: "Destination account name (e.g., Cash)", required: true
  end

  def render(amount:, from_account:, to_account:)
    amount_paise = (amount.to_f * 100).to_i

    <<~PROMPT
      To transfer #{amount} rupees from #{from_account} to #{to_account}:

      ## Understanding Double-Entry Bookkeeping for Transfers

      A transfer between accounts is unique because it doesn't involve income or expenses.
      It simply moves money from one account to another:
      - The source account is CREDITED (decreases)
      - The destination account is DEBITED (increases)

      This keeps your total assets the same while changing where the money is held.

      ## Steps to Transfer Funds

      ### Step 1: Identify Both Accounts
      Use the `list_accounts` tool to find both accounts:
      ```
      list_accounts(type: "Asset")
      ```

      Look for:
      - Source: "#{from_account}"
      - Destination: "#{to_account}"

      Note: If transferring to pay off a credit card, the destination is a Liability account:
      ```
      list_accounts(type: "Liability")
      ```

      ### Step 2: Create the Transfer Transaction
      Use the `create_transaction` tool:

      ```
      create_transaction(
        date: "#{Date.today}",
        description: "Transfer from #{from_account} to #{to_account}",
        entries: [
          {
            account_id: <to_account_id>,
            amount: #{amount_paise},
            entry_type: "debit"
          },
          {
            account_id: <from_account_id>,
            amount: #{amount_paise},
            entry_type: "credit"
          }
        ]
      )
      ```

      ## Important Notes

      - **Amounts are in paise**: #{amount} rupees = #{amount_paise} paise
      - **Entries must balance**: Total debits must equal total credits
      - **Destination is debited**: Money coming IN to an asset account
      - **Source is credited**: Money going OUT of an asset account

      ## Common Transfer Scenarios

      ### Bank to Cash (ATM Withdrawal)
      ```
      create_transaction(
        date: "#{Date.today}",
        description: "ATM withdrawal",
        entries: [
          { account_id: <cash_account_id>, amount: #{amount_paise}, entry_type: "debit" },
          { account_id: <bank_account_id>, amount: #{amount_paise}, entry_type: "credit" }
        ]
      )
      ```

      ### Pay Credit Card Bill
      When paying off a credit card (Liability), you're reducing the liability:
      ```
      create_transaction(
        date: "#{Date.today}",
        description: "Credit card payment",
        entries: [
          { account_id: <credit_card_id>, amount: #{amount_paise}, entry_type: "debit" },
          { account_id: <bank_account_id>, amount: #{amount_paise}, entry_type: "credit" }
        ]
      )
      ```
      Note: Debiting a liability account DECREASES the amount owed.

      ### Bank to Bank Transfer
      Moving money between savings accounts:
      ```
      create_transaction(
        date: "#{Date.today}",
        description: "Transfer between accounts",
        entries: [
          { account_id: <destination_bank_id>, amount: #{amount_paise}, entry_type: "debit" },
          { account_id: <source_bank_id>, amount: #{amount_paise}, entry_type: "credit" }
        ]
      )
      ```

      ## Example: #{amount} rupees from #{from_account} to #{to_account}

      If transferring from HDFC Bank (ID: 1) to Cash (ID: 3):
      ```
      create_transaction(
        date: "#{Date.today}",
        description: "Transfer from #{from_account} to #{to_account}",
        entries: [
          { account_id: 3, amount: #{amount_paise}, entry_type: "debit" },
          { account_id: 1, amount: #{amount_paise}, entry_type: "credit" }
        ]
      )
      ```

      ## Verification
      After the transfer, verify balances using:
      ```
      get_account_balance(account_id: <from_account_id>)
      get_account_balance(account_id: <to_account_id>)
      ```
    PROMPT
  end
end
