# frozen_string_literal: true

# MCP Resource for listing all active accounts
# Provides read-only access to account data for AI clients
class AccountsResource < ApplicationResource
  resource_name "accounts"
  uri "accounts://list"
  description "List of all active accounts with their balances"
  mime_type "application/json"

  def content
    accounts = Account.active.includes(:account_type)
    accounts.map { |a| serialize_account(a) }.to_json
  end
end
