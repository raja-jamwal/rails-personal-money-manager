# frozen_string_literal: true

require "test_helper"

class GetTransactionToolTest < ActiveSupport::TestCase
  def setup
    @tool = GetTransactionTool.new
  end

  # ============================================
  # Success tests
  # ============================================

  test "returns transaction with entries" do
    txn = txns(:salary_credit)

    result = @tool.call(id: txn.id)

    assert result[:success]
    assert_equal txn.id, result[:transaction][:id]
    assert_equal txn.date.to_s, result[:transaction][:date]
    assert_equal txn.description, result[:transaction][:description]
  end

  test "includes all entries for the transaction" do
    txn = txns(:salary_credit)

    result = @tool.call(id: txn.id)

    assert_equal 2, result[:transaction][:entries].size
  end

  test "entry includes account information" do
    txn = txns(:salary_credit)

    result = @tool.call(id: txn.id)

    entry = result[:transaction][:entries].first
    assert entry.key?(:id)
    assert entry.key?(:account_id)
    assert entry.key?(:account_name)
    assert entry.key?(:amount)
    assert entry.key?(:entry_type)
    assert entry.key?(:formatted_amount)
  end

  test "returns transaction notes if present" do
    txn = txns(:salary_credit)

    result = @tool.call(id: txn.id)

    assert_equal txn.notes, result[:transaction][:notes]
  end

  test "returns transaction reference_number if present" do
    txn = txns(:salary_credit)

    result = @tool.call(id: txn.id)

    assert_equal txn.reference_number, result[:transaction][:reference_number]
  end

  # ============================================
  # Error handling tests
  # ============================================

  test "returns error for non-existent transaction" do
    result = @tool.call(id: 999999)

    assert_not result[:success]
    assert_match(/not found/, result[:error])
  end

  test "returns formatted amount" do
    txn = txns(:salary_credit)

    result = @tool.call(id: txn.id)

    assert result[:transaction][:formatted_amount].start_with?("INR")
  end
end
