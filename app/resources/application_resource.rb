# frozen_string_literal: true

# Base class for all MCP resources
# Resources provide read-only data that AI clients can access for context
class ApplicationResource < ActionResource::Base
  protected

  # Format amount from paise to rupees string
  def format_amount(paise)
    "INR #{format('%.2f', paise / 100.0)}"
  end

  # Serialize an account for API response
  def serialize_account(account)
    {
      id: account.id,
      name: account.name,
      description: account.description,
      type: account.account_type.name,
      currency: account.currency,
      is_active: account.is_active,
      balance: account.balance,
      formatted_balance: account.formatted_balance
    }
  end

  # Serialize a transaction for API response
  def serialize_transaction(txn)
    {
      id: txn.id,
      date: txn.date.to_s,
      description: txn.description,
      amount: txn.amount,
      formatted_amount: txn.formatted_amount
    }
  end
end
