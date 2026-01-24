# frozen_string_literal: true

# MCP Tool for deleting a transaction
class DeleteTransactionTool < ApplicationTool
  tool_name "delete_transaction"
  description "Delete a transaction and all its entries"

  arguments do
    required(:id).filled(:integer).description("Transaction ID")
  end

  def call(id:, **)
    service = TransactionService.new
    service.delete_transaction(id)

    success_response(
      message: "Transaction #{id} deleted successfully"
    )
  rescue TransactionService::NotFoundError => e
    error_response(e.message)
  end
end
