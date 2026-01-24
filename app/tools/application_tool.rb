# frozen_string_literal: true

# Base class for all MCP tools
# Tools provide operations that AI clients can invoke
class ApplicationTool < ActionTool::Base
  protected

  # Format amount from paise to rupees string
  def format_amount(paise)
    "INR #{format('%.2f', paise / 100.0)}"
  end

  # Parse amount from rupees to paise
  def parse_amount(rupees)
    (rupees.to_f * 100).to_i
  end

  # Build a success response
  def success_response(data = {})
    { success: true }.merge(data)
  end

  # Build an error response
  def error_response(message, details = {})
    { success: false, error: message }.merge(details)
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
      notes: txn.notes,
      metadata: txn.metadata,
      reference_number: txn.reference_number,
      amount: txn.amount,
      formatted_amount: txn.formatted_amount,
      entries: txn.entries.map { |e| serialize_entry(e) }
    }
  end

  # Serialize a transaction entry for API response
  def serialize_entry(entry)
    {
      id: entry.id,
      account_id: entry.account_id,
      account_name: entry.account.name,
      amount: entry.amount,
      entry_type: entry.entry_type,
      formatted_amount: entry.formatted_amount
    }
  end
end
