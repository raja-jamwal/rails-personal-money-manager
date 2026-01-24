# frozen_string_literal: true

require "test_helper"

class AccountTypesResourceTest < ActiveSupport::TestCase
  setup do
    @resource = AccountTypesResource.new
  end

  # ===========================================
  # Resource metadata tests
  # ===========================================

  test "resource_name is account_types" do
    assert_equal "account_types", AccountTypesResource.resource_name
  end

  test "uri is account_types://list" do
    assert_equal "account_types://list", AccountTypesResource.uri
  end

  test "description is present" do
    assert_equal "List of all account types with their normal balances", AccountTypesResource.description
  end

  test "mime_type is application/json" do
    assert_equal "application/json", AccountTypesResource.mime_type
  end

  # ===========================================
  # Content tests
  # ===========================================

  test "content returns valid JSON" do
    content = @resource.content
    parsed = JSON.parse(content)

    assert_kind_of Array, parsed
  end

  test "content returns all five account types" do
    content = @resource.content
    parsed = JSON.parse(content)

    assert_equal 5, parsed.size

    names = parsed.map { |at| at["name"] }.sort
    assert_equal %w[Asset Equity Expense Income Liability], names
  end

  test "content returns account types with correct structure" do
    content = @resource.content
    parsed = JSON.parse(content)

    account_type = parsed.first
    assert account_type.key?("id")
    assert account_type.key?("name")
    assert account_type.key?("normal_balance")
    assert account_type.key?("classification")
    assert account_type.key?("is_debit_balance")
    assert account_type.key?("is_credit_balance")
  end

  test "asset type has debit normal balance" do
    content = @resource.content
    parsed = JSON.parse(content)

    asset_type = parsed.find { |at| at["name"] == "Asset" }
    assert_equal "debit", asset_type["normal_balance"]
    assert asset_type["is_debit_balance"]
    assert_not asset_type["is_credit_balance"]
  end

  test "liability type has credit normal balance" do
    content = @resource.content
    parsed = JSON.parse(content)

    liability_type = parsed.find { |at| at["name"] == "Liability" }
    assert_equal "credit", liability_type["normal_balance"]
    assert_not liability_type["is_debit_balance"]
    assert liability_type["is_credit_balance"]
  end

  test "income type has credit normal balance" do
    content = @resource.content
    parsed = JSON.parse(content)

    income_type = parsed.find { |at| at["name"] == "Income" }
    assert_equal "credit", income_type["normal_balance"]
    assert income_type["is_credit_balance"]
  end

  test "expense type has debit normal balance" do
    content = @resource.content
    parsed = JSON.parse(content)

    expense_type = parsed.find { |at| at["name"] == "Expense" }
    assert_equal "debit", expense_type["normal_balance"]
    assert expense_type["is_debit_balance"]
  end

  test "account types are ordered by name" do
    content = @resource.content
    parsed = JSON.parse(content)

    names = parsed.map { |at| at["name"] }
    assert_equal names.sort, names
  end
end
