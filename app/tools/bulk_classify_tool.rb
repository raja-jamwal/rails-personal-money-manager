# frozen_string_literal: true

# MCP Tool to classify multiple transactions at once
class BulkClassifyTool < ApplicationTool
  tool_name "bulk_classify"
  description "Classify multiple transactions at once and suggest appropriate accounts. " \
              "Requires Claude Code CLI to be installed."

  arguments do
    required(:transactions).filled(:array).description(
      "Array of transactions to classify. Each item should have: " \
      "description (string), amount (integer in paise), merchant (optional string)"
    )
  end

  def call(transactions:)
    # Validate and parse transactions
    parsed_transactions = parse_transactions(transactions)

    if parsed_transactions[:error]
      return {
        success: false,
        error: parsed_transactions[:error]
      }
    end

    # Check if Claude Code is available first
    unless ClassificationService.claude_code_available?
      return {
        success: false,
        error: "Claude Code CLI is not available. Please install it to use classification.",
        install_instructions: "Visit https://claude.ai/code to install Claude Code CLI"
      }
    end

    results = ClassificationService.bulk_classify(parsed_transactions[:transactions])

    {
      success: true,
      classifications: results.map do |result|
        {
          original: result[:original],
          suggestions: result[:suggestions],
          payment_account_suggestion: result[:payment_account_suggestion],
          is_income: result[:is_income]
        }
      end
    }
  end

  private

  def parse_transactions(transactions)
    parsed = transactions.map.with_index do |txn, index|
      # Handle both string and symbol keys
      txn = txn.transform_keys(&:to_sym) if txn.is_a?(Hash)

      description = txn[:description]
      amount = txn[:amount]
      merchant = txn[:merchant]

      if description.blank?
        return { error: "Transaction at index #{index} is missing description" }
      end

      if amount.blank? || !amount.is_a?(Integer)
        return { error: "Transaction at index #{index} has invalid amount (must be integer in paise)" }
      end

      {
        description: description,
        amount: amount,
        merchant: merchant
      }
    end

    { transactions: parsed }
  end
end
