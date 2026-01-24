# frozen_string_literal: true

require "test_helper"

class AccountsResourceTest < ActiveSupport::TestCase
  setup do
    @resource = AccountsResource.new
  end

  # ===========================================
  # Resource metadata tests
  # ===========================================

  test "resource_name is accounts" do
    assert_equal "accounts", AccountsResource.resource_name
  end

  test "uri is accounts://list" do
    assert_equal "accounts://list", AccountsResource.uri
  end

  test "description is present" do
    assert_equal "List of all active accounts with their balances", AccountsResource.description
  end

  test "mime_type is application/json" do
    assert_equal "application/json", AccountsResource.mime_type
  end

  # ===========================================
  # Content tests
  # ===========================================

  test "content returns valid JSON" do
    content = @resource.content
    parsed = JSON.parse(content)

    assert_kind_of Array, parsed
  end

  test "content returns only active accounts" do
    content = @resource.content
    parsed = JSON.parse(content)

    # Verify all returned accounts are active
    parsed.each do |account|
      assert account["is_active"], "Account #{account['name']} should be active"
    end

    # Verify inactive account is not included
    account_names = parsed.map { |a| a["name"] }
    assert_not_includes account_names, "Old Savings"
  end

  test "content returns accounts with correct structure" do
    content = @resource.content
    parsed = JSON.parse(content)

    account = parsed.first
    assert account.key?("id")
    assert account.key?("name")
    assert account.key?("description")
    assert account.key?("type")
    assert account.key?("currency")
    assert account.key?("is_active")
    assert account.key?("balance")
    assert account.key?("formatted_balance")
  end

  test "content includes accounts of all types" do
    content = @resource.content
    parsed = JSON.parse(content)

    types = parsed.map { |a| a["type"] }.uniq.sort
    assert_includes types, "Asset"
    assert_includes types, "Liability"
    assert_includes types, "Income"
    assert_includes types, "Expense"
    assert_includes types, "Equity"
  end

  test "content returns correct balance for account with transactions" do
    content = @resource.content
    parsed = JSON.parse(content)

    hdfc_account = parsed.find { |a| a["name"] == "HDFC Bank Account" }
    assert hdfc_account.present?

    # HDFC has 10000000 paise debit (salary) - 150000 paise credit (groceries) = 9850000 paise
    expected_balance = 10_000_000 - 150_000
    assert_equal expected_balance, hdfc_account["balance"]
  end
end
