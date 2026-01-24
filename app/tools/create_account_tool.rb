# frozen_string_literal: true

# MCP Tool for creating a new account
class CreateAccountTool < ApplicationTool
  tool_name "create_account"
  description "Create a new account with the specified attributes"

  arguments do
    required(:name).filled(:string).description("The account name")
    required(:account_type_id).filled(:integer).description("The account type ID (1=Asset, 2=Liability, 3=Equity, 4=Income, 5=Expense)")
    optional(:description).maybe(:string).description("Optional description for the account")
    optional(:currency).maybe(:string).description("Currency code (defaults to INR)")
  end

  def call(name:, account_type_id:, description: nil, currency: "INR")
    params = {
      name: name,
      account_type_id: account_type_id,
      description: description,
      currency: currency
    }

    result = AccountService.create_account(params)

    if result[:success]
      success_response(account: serialize_account(result[:account]))
    else
      error_response("Failed to create account", errors: result[:errors])
    end
  end
end
