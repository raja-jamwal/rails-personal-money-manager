# frozen_string_literal: true

# MCP Tool for updating transaction metadata (entries are immutable)
class UpdateTransactionTool < ApplicationTool
  tool_name "update_transaction"
  description "Update transaction metadata (description, notes, date). Entries are immutable and cannot be changed."

  arguments do
    required(:id).filled(:integer).description("Transaction ID")
    optional(:description).maybe(:string).description("New description")
    optional(:notes).maybe(:string).description("New notes")
    optional(:date).maybe(:string).description("New date (YYYY-MM-DD)")
  end

  def call(id:, description: nil, notes: nil, date: nil, **)
    service = TransactionService.new

    params = {}
    params[:description] = description if description.present?
    params[:notes] = notes if notes.present?
    params[:date] = Date.parse(date) if date.present?

    if params.empty?
      return error_response("No update parameters provided. Provide at least one of: description, notes, date")
    end

    txn = service.update_transaction(id, params)

    success_response(
      transaction: serialize_transaction(txn),
      message: "Transaction updated successfully"
    )
  rescue Date::Error => e
    error_response("Invalid date format: #{e.message}")
  rescue TransactionService::NotFoundError => e
    error_response(e.message)
  rescue TransactionService::ValidationError => e
    error_response(e.message)
  end
end
