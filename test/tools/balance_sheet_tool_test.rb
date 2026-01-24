# frozen_string_literal: true

require "test_helper"

class BalanceSheetToolTest < ActiveSupport::TestCase
  def setup
    @tool = BalanceSheetTool.new
  end

  test "tool_name is balance_sheet" do
    assert_equal "balance_sheet", BalanceSheetTool.tool_name
  end

  test "has a description" do
    assert_includes BalanceSheetTool.description.downcase, "balance sheet"
  end

  test "call returns balance sheet data" do
    result = @tool.call

    assert result.key?(:assets)
    assert result.key?(:liabilities)
    assert result.key?(:equity)
    assert result.key?(:net_worth)
  end

  test "call returns assets section with accounts and total" do
    result = @tool.call

    assert result[:assets].key?(:accounts)
    assert result[:assets].key?(:total)
    assert_kind_of Array, result[:assets][:accounts]
    assert_kind_of Integer, result[:assets][:total]
  end

  test "call returns liabilities section with accounts and total" do
    result = @tool.call

    assert result[:liabilities].key?(:accounts)
    assert result[:liabilities].key?(:total)
    assert_kind_of Array, result[:liabilities][:accounts]
    assert_kind_of Integer, result[:liabilities][:total]
  end

  test "call returns equity section with accounts and total" do
    result = @tool.call

    assert result[:equity].key?(:accounts)
    assert result[:equity].key?(:total)
    assert_kind_of Array, result[:equity][:accounts]
    assert_kind_of Integer, result[:equity][:total]
  end

  test "call calculates net_worth as assets minus liabilities" do
    result = @tool.call

    expected_net_worth = result[:assets][:total] - result[:liabilities][:total]
    assert_equal expected_net_worth, result[:net_worth]
  end

  test "call includes account details in assets" do
    result = @tool.call

    hdfc = result[:assets][:accounts].find { |a| a[:name] == "HDFC Bank Account" }
    assert_not_nil hdfc
    assert_equal accounts(:hdfc_bank).id, hdfc[:id]
    assert_equal "INR", hdfc[:currency]
    assert hdfc.key?(:balance)
  end

  test "amounts are returned in paise" do
    result = @tool.call

    hdfc = result[:assets][:accounts].find { |a| a[:name] == "HDFC Bank Account" }
    # Salary 10000000 paise - Groceries 150000 paise = 9850000 paise
    assert_equal 9850000, hdfc[:balance]
  end
end
