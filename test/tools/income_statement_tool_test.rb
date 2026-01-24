# frozen_string_literal: true

require "test_helper"

class IncomeStatementToolTest < ActiveSupport::TestCase
  def setup
    @tool = IncomeStatementTool.new
  end

  test "tool_name is income_statement" do
    assert_equal "income_statement", IncomeStatementTool.tool_name
  end

  test "has a description" do
    assert_includes IncomeStatementTool.description.downcase, "income"
  end

  test "has input schema for start_date and end_date" do
    schema = IncomeStatementTool.input_schema_to_json

    assert schema[:properties].key?(:start_date)
    assert schema[:properties].key?(:end_date)
    assert_includes schema[:required], "start_date"
    assert_includes schema[:required], "end_date"
  end

  test "call returns income statement data" do
    result = @tool.call(
      start_date: (Date.today - 30.days).to_s,
      end_date: Date.today.to_s
    )

    assert result.key?(:period)
    assert result.key?(:income)
    assert result.key?(:expenses)
    assert result.key?(:net_income)
  end

  test "call includes period dates in response" do
    start_date = Date.today - 30.days
    end_date = Date.today

    result = @tool.call(
      start_date: start_date.to_s,
      end_date: end_date.to_s
    )

    assert_equal start_date, result[:period][:start_date]
    assert_equal end_date, result[:period][:end_date]
  end

  test "call returns income section with accounts and total" do
    result = @tool.call(
      start_date: (Date.today - 30.days).to_s,
      end_date: Date.today.to_s
    )

    assert result[:income].key?(:accounts)
    assert result[:income].key?(:total)
    assert_kind_of Array, result[:income][:accounts]
    assert_kind_of Integer, result[:income][:total]
  end

  test "call returns expenses section with accounts and total" do
    result = @tool.call(
      start_date: (Date.today - 30.days).to_s,
      end_date: Date.today.to_s
    )

    assert result[:expenses].key?(:accounts)
    assert result[:expenses].key?(:total)
    assert_kind_of Array, result[:expenses][:accounts]
    assert_kind_of Integer, result[:expenses][:total]
  end

  test "call calculates net_income as income minus expenses" do
    result = @tool.call(
      start_date: (Date.today - 30.days).to_s,
      end_date: Date.today.to_s
    )

    expected_net_income = result[:income][:total] - result[:expenses][:total]
    assert_equal expected_net_income, result[:net_income]
  end

  test "call parses date strings correctly" do
    # Use explicit date format
    result = @tool.call(
      start_date: "2024-01-01",
      end_date: "2024-01-31"
    )

    assert_equal Date.parse("2024-01-01"), result[:period][:start_date]
    assert_equal Date.parse("2024-01-31"), result[:period][:end_date]
  end

  test "call excludes transactions outside date range" do
    # Use dates with no transactions
    result = @tool.call(
      start_date: (Date.today - 100.days).to_s,
      end_date: (Date.today - 90.days).to_s
    )

    assert_equal 0, result[:income][:total]
    assert_equal 0, result[:expenses][:total]
    assert_equal 0, result[:net_income]
  end

  test "amounts are returned in paise" do
    result = @tool.call(
      start_date: (Date.today - 30.days).to_s,
      end_date: Date.today.to_s
    )

    salary = result[:income][:accounts].find { |a| a[:name] == "Salary" }
    assert_not_nil salary
    # Salary is 100000.00 INR = 10000000 paise
    assert_equal 10000000, salary[:balance]
  end
end
