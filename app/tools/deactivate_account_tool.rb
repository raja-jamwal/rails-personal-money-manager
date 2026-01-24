# frozen_string_literal: true

# MCP Tool for deactivating (soft deleting) an account
class DeactivateAccountTool < ApplicationTool
  tool_name "deactivate_account"
  description "Deactivate (soft delete) an account by setting it to inactive"

  arguments do
    required(:id).filled(:integer).description("The account ID to deactivate")
  end

  def call(id:)
    result = AccountService.deactivate_account(id)

    if result[:success]
      success_response(
        account: serialize_account(result[:account]),
        message: "Account successfully deactivated"
      )
    else
      error_response(result[:error])
    end
  end
end
