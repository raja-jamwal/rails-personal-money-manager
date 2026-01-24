# frozen_string_literal: true

# MCP Tool for getting an account's balance
class GetAccountBalanceTool < ApplicationTool
  tool_name "get_account_balance"
  description "Get the current balance of an account"

  arguments do
    required(:id).filled(:integer).description("The account ID")
  end

  def call(id:)
    result = AccountService.get_account_balance(id)

    if result[:success]
      success_response(
        account_id: result[:account_id],
        account_name: result[:account_name],
        balance: result[:balance],
        formatted_balance: result[:formatted_balance],
        currency: result[:currency]
      )
    else
      error_response(result[:error])
    end
  end
end
