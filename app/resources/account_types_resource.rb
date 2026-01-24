# frozen_string_literal: true

# MCP Resource for listing all account types
# Provides read-only access to account type data for AI clients
class AccountTypesResource < ApplicationResource
  resource_name "account_types"
  uri "account_types://list"
  description "List of all account types with their normal balances"
  mime_type "application/json"

  def content
    account_types = AccountType.all.order(:name)
    account_types.map { |at| serialize_account_type(at) }.to_json
  end

  private

  def serialize_account_type(account_type)
    {
      id: account_type.id,
      name: account_type.name,
      normal_balance: account_type.normal_balance,
      classification: account_type.classification,
      is_debit_balance: account_type.debit_balance?,
      is_credit_balance: account_type.credit_balance?
    }
  end
end
