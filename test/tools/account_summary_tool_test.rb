# frozen_string_literal: true

require "test_helper"

class AccountSummaryToolTest < ActiveSupport::TestCase
  def setup
    @tool = AccountSummaryTool.new
  end

  test "tool_name is account_summary" do
    assert_equal "account_summary", AccountSummaryTool.tool_name
  end

  test "has a description" do
    assert_includes AccountSummaryTool.description.downcase, "account"
  end

  test "has input schema for account_id (required) and dates (optional)" do
    schema = AccountSummaryTool.input_schema_to_json

    assert schema[:properties].key?(:account_id)
    assert schema[:properties].key?(:start_date)
    assert schema[:properties].key?(:end_date)
    assert_includes schema[:required], "account_id"
    refute_includes schema[:required], "start_date"
    refute_includes schema[:required], "end_date"
  end

  test "call returns account summary data" do
    result = @tool.call(account_id: accounts(:hdfc_bank).id)

    assert result.key?(:account)
    assert result.key?(:period)
    assert result.key?(:summary)
    assert result.key?(:transactions)
  end

  test "call returns account details" do
    result = @tool.call(account_id: accounts(:hdfc_bank).id)

    assert_equal accounts(:hdfc_bank).id, result[:account][:id]
    assert_equal "HDFC Bank Account", result[:account][:name]
    assert_equal "Asset", result[:account][:type]
    assert_equal "INR", result[:account][:currency]
  end

  test "call returns summary with totals" do
    result = @tool.call(account_id: accounts(:hdfc_bank).id)

    assert result[:summary].key?(:total_debits)
    assert result[:summary].key?(:total_credits)
    assert result[:summary].key?(:balance)
    assert result[:summary].key?(:transaction_count)
  end

  test "call calculates totals correctly for asset account" do
    result = @tool.call(account_id: accounts(:hdfc_bank).id)

    # HDFC: 10000000 debit (salary), 150000 credit (groceries)
    assert_equal 10000000, result[:summary][:total_debits]
    assert_equal 150000, result[:summary][:total_credits]
    assert_equal 9850000, result[:summary][:balance]
    assert_equal 2, result[:summary][:transaction_count]
  end

  test "call returns transaction list" do
    result = @tool.call(account_id: accounts(:hdfc_bank).id)

    assert_kind_of Array, result[:transactions]
    assert_equal 2, result[:transactions].size

    txn = result[:transactions].first
    assert txn.key?(:id)
    assert txn.key?(:date)
    assert txn.key?(:description)
    assert txn.key?(:entry_type)
    assert txn.key?(:amount)
  end

  test "call without date filters returns nil period dates" do
    result = @tool.call(account_id: accounts(:hdfc_bank).id)

    assert_nil result[:period][:start_date]
    assert_nil result[:period][:end_date]
  end

  test "call with start_date only filters transactions" do
    start_date = Date.today - 2.days

    result = @tool.call(
      account_id: accounts(:hdfc_bank).id,
      start_date: start_date.to_s
    )

    assert_equal start_date, result[:period][:start_date]
    assert_nil result[:period][:end_date]
  end

  test "call with end_date only filters transactions" do
    end_date = Date.today - 4.days

    result = @tool.call(
      account_id: accounts(:hdfc_bank).id,
      end_date: end_date.to_s
    )

    assert_nil result[:period][:start_date]
    assert_equal end_date, result[:period][:end_date]
  end

  test "call with both dates filters transactions" do
    start_date = Date.today - 30.days
    end_date = Date.today

    result = @tool.call(
      account_id: accounts(:hdfc_bank).id,
      start_date: start_date.to_s,
      end_date: end_date.to_s
    )

    assert_equal start_date, result[:period][:start_date]
    assert_equal end_date, result[:period][:end_date]
  end

  test "call raises error for invalid account_id" do
    assert_raises(ActiveRecord::RecordNotFound) do
      @tool.call(account_id: 99999)
    end
  end

  test "call calculates totals correctly for income account" do
    result = @tool.call(account_id: accounts(:salary).id)

    # Salary: 10000000 credit
    assert_equal 0, result[:summary][:total_debits]
    assert_equal 10000000, result[:summary][:total_credits]
    # For credit-normal account: balance = credits - debits
    assert_equal 10000000, result[:summary][:balance]
  end

  test "amounts are returned in paise" do
    result = @tool.call(account_id: accounts(:hdfc_bank).id)

    # All amounts should be in paise
    assert_equal 10000000, result[:summary][:total_debits]  # 100000.00 INR
    assert_equal 150000, result[:summary][:total_credits]   # 1500.00 INR
    assert_equal 9850000, result[:summary][:balance]        # 98500.00 INR
  end
end
