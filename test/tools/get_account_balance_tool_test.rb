# frozen_string_literal: true

require "test_helper"

class GetAccountBalanceToolTest < ActiveSupport::TestCase
  setup do
    @tool = GetAccountBalanceTool.new
  end

  # ===========================================
  # Basic functionality tests
  # ===========================================

  test "tool_name is get_account_balance" do
    assert_equal "get_account_balance", GetAccountBalanceTool.tool_name
  end

  test "call returns balance details" do
    account = accounts(:hdfc_bank)
    result = @tool.call(id: account.id)

    assert result[:success]
    assert_equal account.id, result[:account_id]
    assert_equal account.name, result[:account_name]
    assert_equal account.balance, result[:balance]
    assert_equal account.formatted_balance, result[:formatted_balance]
    assert_equal account.currency, result[:currency]
  end

  test "call returns correct structure" do
    account = accounts(:cash)
    result = @tool.call(id: account.id)

    assert result[:success]
    assert result.key?(:account_id)
    assert result.key?(:account_name)
    assert result.key?(:balance)
    assert result.key?(:formatted_balance)
    assert result.key?(:currency)
  end

  # ===========================================
  # Balance calculation tests
  # ===========================================

  test "call returns zero balance for account with no entries" do
    account = accounts(:opening_balance_equity)
    result = @tool.call(id: account.id)

    assert result[:success]
    assert_equal 0, result[:balance]
    assert_equal "INR 0.00", result[:formatted_balance]
  end

  test "call returns correct balance for asset account with transactions" do
    # HDFC bank has: 10000000 debit (salary), 150000 credit (groceries)
    # For asset (debit-normal): balance = debits - credits = 10000000 - 150000 = 9850000
    account = accounts(:hdfc_bank)
    result = @tool.call(id: account.id)

    assert result[:success]
    assert_equal 9850000, result[:balance]
    assert_equal "INR 98500.00", result[:formatted_balance]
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
  # Currency tests
  # ===========================================

  test "call returns correct currency" do
    account = accounts(:hdfc_bank)
    result = @tool.call(id: account.id)

    assert result[:success]
    assert_equal "INR", result[:currency]
  end
end
