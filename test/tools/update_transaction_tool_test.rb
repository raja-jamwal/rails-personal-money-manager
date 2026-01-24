# frozen_string_literal: true

require "test_helper"

class UpdateTransactionToolTest < ActiveSupport::TestCase
  def setup
    @tool = UpdateTransactionTool.new
  end

  # ============================================
  # Success tests
  # ============================================

  test "updates description" do
    txn = txns(:grocery_purchase)

    result = @tool.call(id: txn.id, description: "Updated grocery description")

    assert result[:success]
    assert_equal "Transaction updated successfully", result[:message]
    assert_equal "Updated grocery description", result[:transaction][:description]
  end

  test "updates notes" do
    txn = txns(:coffee_expense)

    result = @tool.call(id: txn.id, notes: "New notes for coffee")

    assert result[:success]
    assert_equal "New notes for coffee", result[:transaction][:notes]
  end

  test "updates date" do
    txn = txns(:grocery_purchase)
    new_date = (Date.today - 10.days).to_s

    result = @tool.call(id: txn.id, date: new_date)

    assert result[:success]
    assert_equal new_date, result[:transaction][:date]
  end

  test "updates multiple fields at once" do
    txn = txns(:grocery_purchase)

    result = @tool.call(
      id: txn.id,
      description: "New description",
      notes: "New notes",
      date: (Date.today - 5.days).to_s
    )

    assert result[:success]
    assert_equal "New description", result[:transaction][:description]
    assert_equal "New notes", result[:transaction][:notes]
  end

  test "preserves entries when updating" do
    txn = txns(:grocery_purchase)
    original_entry_count = txn.entries.count

    result = @tool.call(id: txn.id, description: "Updated")

    assert result[:success]
    assert_equal original_entry_count, result[:transaction][:entries].size
  end

  # ============================================
  # Error handling tests
  # ============================================

  test "returns error when no parameters provided" do
    txn = txns(:grocery_purchase)

    result = @tool.call(id: txn.id)

    assert_not result[:success]
    assert_match(/No update parameters provided/, result[:error])
  end

  test "returns error for non-existent transaction" do
    result = @tool.call(id: 999999, description: "Updated")

    assert_not result[:success]
    assert_match(/not found/, result[:error])
  end

  test "returns error for invalid date format" do
    txn = txns(:grocery_purchase)

    result = @tool.call(id: txn.id, date: "invalid-date")

    assert_not result[:success]
    assert_match(/Invalid date format/, result[:error])
  end

  test "returns error when only empty strings provided" do
    txn = txns(:grocery_purchase)

    # Empty strings are treated as "no parameter provided"
    result = @tool.call(id: txn.id, description: "", notes: "")

    assert_not result[:success]
    assert_match(/No update parameters provided/, result[:error])
  end

  # ============================================
  # Database integrity tests
  # ============================================

  test "persists changes to database" do
    txn = txns(:grocery_purchase)

    @tool.call(id: txn.id, description: "Persisted description")

    txn.reload
    assert_equal "Persisted description", txn.description
  end

  test "does not modify database when no valid parameters" do
    txn = txns(:grocery_purchase)
    original_description = txn.description

    # Empty strings are treated as "no parameter" so nothing changes
    @tool.call(id: txn.id, description: "")

    txn.reload
    assert_equal original_description, txn.description
  end
end
