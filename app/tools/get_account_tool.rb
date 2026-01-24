# frozen_string_literal: true

# MCP Tool for getting a single account with balance
class GetAccountTool < ApplicationTool
  tool_name "get_account"
  description "Get a single account by ID with its current balance"

  arguments do
    required(:id).filled(:integer).description("The account ID")
  end

  def call(id:)
    result = AccountService.get_account(id)

    if result[:success]
      success_response(
        account: serialize_account(result[:account]),
        balance: result[:balance],
        formatted_balance: result[:formatted_balance]
      )
    else
      error_response(result[:error])
    end
  end
end
