# frozen_string_literal: true

# MCP Tool for getting a single transaction with entries
class GetTransactionTool < ApplicationTool
  tool_name "get_transaction"
  description "Get a single transaction with all its entries"

  arguments do
    required(:id).filled(:integer).description("Transaction ID")
  end

  def call(id:, **)
    service = TransactionService.new
    txn = service.get_transaction(id)

    success_response(transaction: serialize_transaction(txn))
  rescue TransactionService::NotFoundError => e
    error_response(e.message)
  end
end
