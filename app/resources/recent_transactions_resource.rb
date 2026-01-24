# frozen_string_literal: true

# MCP Resource for listing recent transactions
# Provides read-only access to recent transaction data for AI clients
class RecentTransactionsResource < ApplicationResource
  resource_name "recent_transactions"
  uri "transactions://recent"
  description "The 20 most recent transactions with their entries"
  mime_type "application/json"

  RECENT_LIMIT = 20

  def content
    transactions = Txn.recent.includes(entries: :account).limit(RECENT_LIMIT)
    transactions.map { |txn| serialize_transaction_with_entries(txn) }.to_json
  end

  private

  def serialize_transaction_with_entries(txn)
    base = serialize_transaction(txn)
    base[:entries] = txn.entries.map { |entry| serialize_entry(entry) }
    base
  end

  def serialize_entry(entry)
    {
      id: entry.id,
      account_id: entry.account_id,
      account_name: entry.account.name,
      amount: entry.amount,
      formatted_amount: entry.formatted_amount,
      entry_type: entry.entry_type
    }
  end
end
