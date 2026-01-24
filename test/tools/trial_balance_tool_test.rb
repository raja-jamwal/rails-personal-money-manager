# frozen_string_literal: true

require "test_helper"

class TrialBalanceToolTest < ActiveSupport::TestCase
  def setup
    @tool = TrialBalanceTool.new
  end

  test "tool_name is trial_balance" do
    assert_equal "trial_balance", TrialBalanceTool.tool_name
  end

  test "has a description" do
    assert_includes TrialBalanceTool.description.downcase, "trial balance"
  end

  test "call returns trial balance data" do
    result = @tool.call

    assert result.key?(:accounts)
    assert result.key?(:totals)
  end

  test "call returns accounts array" do
    result = @tool.call

    assert_kind_of Array, result[:accounts]
    assert result[:accounts].size > 0
  end

  test "call returns totals with required keys" do
    result = @tool.call

    assert result[:totals].key?(:total_debits)
    assert result[:totals].key?(:total_credits)
    assert result[:totals].key?(:difference)
    assert result[:totals].key?(:is_balanced)
  end

  test "call returns balanced trial balance" do
    result = @tool.call

    assert result[:totals][:is_balanced], "Trial balance should be balanced"
    assert_equal 0, result[:totals][:difference]
    assert_equal result[:totals][:total_debits], result[:totals][:total_credits]
  end

  test "call includes account details" do
    result = @tool.call

    hdfc = result[:accounts].find { |a| a[:name] == "HDFC Bank Account" }
    assert_not_nil hdfc
    assert_equal accounts(:hdfc_bank).id, hdfc[:id]
    assert_equal "Asset", hdfc[:type]
    assert hdfc.key?(:debit_balance)
    assert hdfc.key?(:credit_balance)
  end

  test "call excludes accounts with no activity" do
    result = @tool.call

    # Opening Balance Equity has no entries in fixtures
    equity_account = result[:accounts].find { |a| a[:name] == "Opening Balance Equity" }
    assert_nil equity_account
  end

  test "call shows debit balance for asset accounts" do
    result = @tool.call

    hdfc = result[:accounts].find { |a| a[:name] == "HDFC Bank Account" }
    assert_not_nil hdfc

    # HDFC: 10000000 debit - 150000 credit = 9850000 debit balance
    assert_equal 9850000, hdfc[:debit_balance]
    assert_equal 0, hdfc[:credit_balance]
  end

  test "call shows credit balance for income accounts" do
    result = @tool.call

    salary = result[:accounts].find { |a| a[:name] == "Salary" }
    assert_not_nil salary

    # Salary: 10000000 credit balance
    assert_equal 0, salary[:debit_balance]
    assert_equal 10000000, salary[:credit_balance]
  end

  test "call shows debit balance for expense accounts" do
    result = @tool.call

    groceries = result[:accounts].find { |a| a[:name] == "Groceries" }
    assert_not_nil groceries

    # Groceries: 150000 debit balance
    assert_equal 150000, groceries[:debit_balance]
    assert_equal 0, groceries[:credit_balance]
  end

  test "accounts are sorted by type then name" do
    result = @tool.call

    types = result[:accounts].map { |a| a[:type] }

    # Assets should come before Income, Income before Expense
    asset_idx = types.index("Asset")
    income_idx = types.index("Income")
    expense_idx = types.index("Expense")

    if asset_idx && income_idx
      assert asset_idx < income_idx, "Assets should appear before Income"
    end

    if income_idx && expense_idx
      assert income_idx < expense_idx, "Income should appear before Expenses"
    end
  end

  test "amounts are returned in paise" do
    result = @tool.call

    hdfc = result[:accounts].find { |a| a[:name] == "HDFC Bank Account" }
    # Balance should be 9850000 paise (98500.00 INR)
    assert_equal 9850000, hdfc[:debit_balance]
  end

  test "handles accounts with negative normal balance" do
    result = @tool.call

    # Cash account has 0 debits and 35000 credits = negative for debit-normal
    cash = result[:accounts].find { |a| a[:name] == "Cash" }
    assert_not_nil cash

    # For asset (debit-normal) with more credits than debits,
    # it should show as a credit balance
    assert_equal 0, cash[:debit_balance]
    assert_equal 35000, cash[:credit_balance]
  end
end
