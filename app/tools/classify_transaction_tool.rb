# frozen_string_literal: true

# MCP Tool to classify a transaction and suggest appropriate accounts
class ClassifyTransactionTool < ApplicationTool
  tool_name "classify_transaction"
  description "Classify a transaction and suggest appropriate accounts using AI. " \
              "Requires Claude Code CLI to be installed."

  arguments do
    required(:description).filled(:string).description("Transaction description (e.g., 'SWIGGY ORDER 12345')")
    required(:amount).filled(:integer).description("Transaction amount in paise (e.g., 45000 for INR 450)")
    optional(:merchant).maybe(:string).description("Optional merchant name for better classification")
  end

  def call(description:, amount:, merchant: nil)
    result = ClassificationService.classify(
      description: description,
      amount: amount,
      merchant: merchant
    )

    if result[:success]
      {
        success: true,
        suggestions: result[:suggestions],
        payment_account_suggestion: result[:payment_account_suggestion],
        is_income: result[:is_income],
        original_description: description,
        original_amount: amount,
        formatted_amount: format_amount(amount)
      }
    else
      {
        success: false,
        error: result[:error],
        install_instructions: result[:install_instructions]
      }
    end
  end
end
