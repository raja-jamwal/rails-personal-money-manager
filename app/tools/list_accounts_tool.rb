# frozen_string_literal: true

# MCP Tool for listing accounts with optional filters
class ListAccountsTool < ApplicationTool
  tool_name "list_accounts"
  description "List all accounts with optional filters by type and active status"

  arguments do
    optional(:type).maybe(:string).description("Filter by account type (Asset, Liability, Income, Expense, Equity) or type ID")
    optional(:active).maybe(:bool).description("Filter by active status (true/false)")
  end

  def call(type: nil, active: nil)
    filters = {}
    filters[:type] = type if type.present?
    filters[:active] = active unless active.nil?

    result = AccountService.list_accounts(filters)

    if result[:success]
      accounts_data = result[:accounts].map { |account| serialize_account(account) }
      success_response(accounts: accounts_data, count: accounts_data.size)
    else
      error_response(result[:error])
    end
  end
end
