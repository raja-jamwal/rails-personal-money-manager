# frozen_string_literal: true

# MCP Tool for creating a new transaction with double-entry bookkeeping entries
class CreateTransactionTool < ApplicationTool
  tool_name "create_transaction"
  description "Create a new transaction with double-entry bookkeeping entries"

  arguments do
    required(:date).filled(:string).description("Transaction date (YYYY-MM-DD)")
    required(:description).filled(:string).description("Transaction description")
    required(:entries).filled(:array).description("Transaction entries - array of objects with account_id (integer), amount (integer in paise), entry_type (debit/credit)")
    optional(:notes).maybe(:string).description("Additional notes")
    optional(:reference_number).maybe(:string).description("Reference number for the transaction")
  end

  def call(date:, description:, entries:, notes: nil, reference_number: nil, **)
    service = TransactionService.new

    # Parse entries to ensure proper format
    parsed_entries = parse_entries(entries)

    params = {
      date: Date.parse(date),
      description: description,
      notes: notes,
      reference_number: reference_number,
      entries: parsed_entries
    }.compact

    txn = service.create_transaction(params)

    success_response(
      transaction: serialize_transaction(txn),
      message: "Transaction created successfully"
    )
  rescue Date::Error => e
    error_response("Invalid date format: #{e.message}")
  rescue TransactionService::ValidationError => e
    error_response(e.message)
  end

  private

  # Parse entries array to ensure proper format with symbolized keys
  # Preserves nil values so the service can properly validate them
  def parse_entries(entries)
    return [] unless entries.is_a?(Array)

    entries.map do |entry|
      # Handle both string and symbol keys
      entry = entry.transform_keys(&:to_sym) if entry.respond_to?(:transform_keys)

      {
        account_id: entry[:account_id].present? ? entry[:account_id].to_i : nil,
        amount: entry[:amount].present? ? entry[:amount].to_i : nil,
        entry_type: entry[:entry_type].to_s
      }
    end
  end
end
