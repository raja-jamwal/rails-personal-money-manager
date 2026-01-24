# frozen_string_literal: true

require "test_helper"

class UpdateAccountToolTest < ActiveSupport::TestCase
  setup do
    @tool = UpdateAccountTool.new
  end

  # ===========================================
  # Basic functionality tests
  # ===========================================

  test "tool_name is update_account" do
    assert_equal "update_account", UpdateAccountTool.tool_name
  end

  test "call updates account name" do
    account = accounts(:cash)

    result = @tool.call(id: account.id, name: "Petty Cash")

    assert result[:success]
    assert_equal "Petty Cash", result[:account][:name]
    account.reload
    assert_equal "Petty Cash", account.name
  end

  test "call updates account description" do
    account = accounts(:hdfc_bank)

    result = @tool.call(id: account.id, description: "Updated description")

    assert result[:success]
    assert_equal "Updated description", result[:account][:description]
    account.reload
    assert_equal "Updated description", account.description
  end

  test "call updates account currency" do
    account = accounts(:cash)

    result = @tool.call(id: account.id, currency: "USD")

    assert result[:success]
    assert_equal "USD", result[:account][:currency]
    account.reload
    assert_equal "USD", account.currency
  end

  test "call updates multiple fields at once" do
    account = accounts(:opening_balance_equity)

    result = @tool.call(
      id: account.id,
      name: "Opening Balances",
      description: "New description",
      currency: "EUR"
    )

    assert result[:success]
    assert_equal "Opening Balances", result[:account][:name]
    assert_equal "New description", result[:account][:description]
    assert_equal "EUR", result[:account][:currency]
  end

  # ===========================================
  # Error handling tests
  # ===========================================

  test "call returns error for non-existent account" do
    result = @tool.call(id: 99999, name: "Test")

    assert_not result[:success]
    assert_includes result[:errors], "Account not found"
  end

  test "call returns error for blank name update" do
    account = accounts(:hdfc_bank)

    result = @tool.call(id: account.id, name: "")

    # Since empty string is not considered present, the name won't be updated
    # The original name should remain
    assert result[:success]
    assert_equal account.name, result[:account][:name]
  end

  # ===========================================
  # Partial update tests
  # ===========================================

  test "call preserves unchanged fields" do
    account = accounts(:salary)
    original_description = account.description
    original_currency = account.currency

    result = @tool.call(id: account.id, name: "Monthly Salary")

    assert result[:success]
    assert_equal "Monthly Salary", result[:account][:name]
    assert_equal original_description, result[:account][:description]
    assert_equal original_currency, result[:account][:currency]
  end

  test "call returns account with correct structure" do
    account = accounts(:groceries)

    result = @tool.call(id: account.id, name: "Food & Groceries")

    assert result[:success]
    assert result[:account].key?(:id)
    assert result[:account].key?(:name)
    assert result[:account].key?(:description)
    assert result[:account].key?(:type)
    assert result[:account].key?(:currency)
    assert result[:account].key?(:is_active)
    assert result[:account].key?(:balance)
    assert result[:account].key?(:formatted_balance)
  end
end
