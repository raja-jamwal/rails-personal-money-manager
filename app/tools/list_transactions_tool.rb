# frozen_string_literal: true

# MCP Tool for listing transactions with optional filters
class ListTransactionsTool < ApplicationTool
  tool_name "list_transactions"
  description "List transactions with optional filters for date range and account"

  arguments do
    optional(:start_date).maybe(:string).description("Filter transactions on or after this date (YYYY-MM-DD)")
    optional(:end_date).maybe(:string).description("Filter transactions on or before this date (YYYY-MM-DD)")
    optional(:account_id).maybe(:integer).description("Filter transactions involving this account")
  end

  def call(start_date: nil, end_date: nil, account_id: nil, **)
    service = TransactionService.new

    filters = {}
    filters[:start_date] = Date.parse(start_date) if start_date.present?
    filters[:end_date] = Date.parse(end_date) if end_date.present?
    filters[:account_id] = account_id if account_id.present?

    transactions = service.list_transactions(filters)

    success_response(
      transactions: transactions.map { |txn| serialize_transaction(txn) },
      count: transactions.size,
      filters: {
        start_date: start_date,
        end_date: end_date,
        account_id: account_id
      }.compact
    )
  rescue Date::Error => e
    error_response("Invalid date format: #{e.message}")
  end
end
