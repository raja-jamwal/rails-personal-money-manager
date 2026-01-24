# frozen_string_literal: true

# MCP Tool for updating an existing account
class UpdateAccountTool < ApplicationTool
  tool_name "update_account"
  description "Update an existing account's attributes"

  arguments do
    required(:id).filled(:integer).description("The account ID to update")
    optional(:name).maybe(:string).description("New account name")
    optional(:description).maybe(:string).description("New account description")
    optional(:currency).maybe(:string).description("New currency code")
  end

  def call(id:, name: nil, description: nil, currency: nil)
    params = {}
    params[:name] = name if name.present?
    params[:description] = description if description.present?
    params[:currency] = currency if currency.present?

    result = AccountService.update_account(id, params)

    if result[:success]
      success_response(account: serialize_account(result[:account]))
    else
      error_response("Failed to update account", errors: result[:errors])
    end
  end
end
