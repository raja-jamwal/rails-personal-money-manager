# frozen_string_literal: true

require "test_helper"

class GetAccountToolTest < ActiveSupport::TestCase
  setup do
    @tool = GetAccountTool.new
  end

  # ===========================================
  # Basic functionality tests
  # ===========================================

  test "tool_name is get_account" do
    assert_equal "get_account", GetAccountTool.tool_name
  end

  test "call returns account with balance" do
    account = accounts(:hdfc_bank)
    result = @tool.call(id: account.id)

    assert result[:success]
    assert_equal account.id, result[:account][:id]
    assert_equal account.name, result[:account][:name]
    assert_equal account.balance, result[:balance]
    assert_equal account.formatted_balance, result[:formatted_balance]
  end

  test "call returns account with correct structure" do
    account = accounts(:cash)
    result = @tool.call(id: account.id)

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

  # ===========================================
  # Error handling tests
  # ===========================================

  test "call returns error for non-existent account" do
    result = @tool.call(id: 99999)

    assert_not result[:success]
    assert_equal "Account not found", result[:error]
  end

  # ===========================================
  # Account type tests
  # ===========================================

  test "call returns correct account type name" do
    account = accounts(:salary)
    result = @tool.call(id: account.id)

    assert result[:success]
    assert_equal "Income", result[:account][:type]
  end

  test "call returns expense account correctly" do
    account = accounts(:groceries)
    result = @tool.call(id: account.id)

    assert result[:success]
    assert_equal "Expense", result[:account][:type]
    assert_equal "Groceries", result[:account][:name]
  end
end
