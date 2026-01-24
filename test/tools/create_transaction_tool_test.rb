# frozen_string_literal: true

require "test_helper"

class CreateTransactionToolTest < ActiveSupport::TestCase
  def setup
    @tool = CreateTransactionTool.new
  end

  # ============================================
  # Success tests
  # ============================================

  test "creates transaction with valid entries" do
    entries = [
      { account_id: accounts(:groceries).id, amount: 10000, entry_type: "debit" },
      { account_id: accounts(:hdfc_bank).id, amount: 10000, entry_type: "credit" }
    ]

    result = @tool.call(
      date: Date.today.to_s,
      description: "Test purchase",
      entries: entries
    )

    assert result[:success]
    assert_equal "Transaction created successfully", result[:message]
    assert_not_nil result[:transaction][:id]
    assert_equal Date.today.to_s, result[:transaction][:date]
    assert_equal "Test purchase", result[:transaction][:description]
    assert_equal 2, result[:transaction][:entries].size
  end

  test "creates transaction with notes" do
    entries = [
      { account_id: accounts(:dining).id, amount: 5000, entry_type: "debit" },
      { account_id: accounts(:cash).id, amount: 5000, entry_type: "credit" }
    ]

    result = @tool.call(
      date: Date.today.to_s,
      description: "Lunch",
      entries: entries,
      notes: "Team lunch"
    )

    assert result[:success]
    assert_equal "Team lunch", result[:transaction][:notes]
  end

  test "creates transaction with reference_number" do
    entries = [
      { account_id: accounts(:hdfc_bank).id, amount: 50000, entry_type: "debit" },
      { account_id: accounts(:salary).id, amount: 50000, entry_type: "credit" }
    ]

    result = @tool.call(
      date: Date.today.to_s,
      description: "Salary",
      entries: entries,
      reference_number: "SAL-2024-001"
    )

    assert result[:success]
    assert_equal "SAL-2024-001", result[:transaction][:reference_number]
  end

  test "creates transaction with multiple entries" do
    entries = [
      { account_id: accounts(:groceries).id, amount: 10000, entry_type: "debit" },
      { account_id: accounts(:hdfc_bank).id, amount: 6000, entry_type: "credit" },
      { account_id: accounts(:cash).id, amount: 4000, entry_type: "credit" }
    ]

    result = @tool.call(
      date: Date.today.to_s,
      description: "Split payment groceries",
      entries: entries
    )

    assert result[:success]
    assert_equal 3, result[:transaction][:entries].size
    assert_equal 10000, result[:transaction][:amount]
  end

  test "handles entries with string keys" do
    entries = [
      { "account_id" => accounts(:groceries).id, "amount" => 5000, "entry_type" => "debit" },
      { "account_id" => accounts(:hdfc_bank).id, "amount" => 5000, "entry_type" => "credit" }
    ]

    result = @tool.call(
      date: Date.today.to_s,
      description: "String keys test",
      entries: entries
    )

    assert result[:success]
    assert_equal 2, result[:transaction][:entries].size
  end

  # ============================================
  # Validation error tests
  # ============================================

  test "returns error for invalid date format" do
    entries = [
      { account_id: accounts(:groceries).id, amount: 5000, entry_type: "debit" },
      { account_id: accounts(:hdfc_bank).id, amount: 5000, entry_type: "credit" }
    ]

    result = @tool.call(
      date: "invalid-date",
      description: "Test",
      entries: entries
    )

    assert_not result[:success]
    assert_match(/Invalid date format/, result[:error])
  end

  test "returns error for empty entries" do
    result = @tool.call(
      date: Date.today.to_s,
      description: "No entries",
      entries: []
    )

    assert_not result[:success]
    assert_match(/Entries must be an array with at least 2 entries/, result[:error])
  end

  test "returns error for single entry" do
    entries = [
      { account_id: accounts(:groceries).id, amount: 5000, entry_type: "debit" }
    ]

    result = @tool.call(
      date: Date.today.to_s,
      description: "Single entry",
      entries: entries
    )

    assert_not result[:success]
    assert_match(/at least 2 entries/, result[:error])
  end

  test "returns error for unbalanced entries" do
    entries = [
      { account_id: accounts(:groceries).id, amount: 10000, entry_type: "debit" },
      { account_id: accounts(:hdfc_bank).id, amount: 5000, entry_type: "credit" }
    ]

    result = @tool.call(
      date: Date.today.to_s,
      description: "Unbalanced",
      entries: entries
    )

    assert_not result[:success]
    assert_match(/does not balance/, result[:error])
  end

  test "returns error for missing account_id in entry" do
    entries = [
      { amount: 5000, entry_type: "debit" },
      { account_id: accounts(:hdfc_bank).id, amount: 5000, entry_type: "credit" }
    ]

    result = @tool.call(
      date: Date.today.to_s,
      description: "Missing account",
      entries: entries
    )

    assert_not result[:success]
    assert_match(/account_id is required/, result[:error])
  end

  test "returns error for invalid entry_type" do
    entries = [
      { account_id: accounts(:groceries).id, amount: 5000, entry_type: "invalid" },
      { account_id: accounts(:hdfc_bank).id, amount: 5000, entry_type: "credit" }
    ]

    result = @tool.call(
      date: Date.today.to_s,
      description: "Invalid type",
      entries: entries
    )

    assert_not result[:success]
    assert_match(/entry_type must be 'debit' or 'credit'/, result[:error])
  end

  test "returns error for zero amount" do
    entries = [
      { account_id: accounts(:groceries).id, amount: 0, entry_type: "debit" },
      { account_id: accounts(:hdfc_bank).id, amount: 5000, entry_type: "credit" }
    ]

    result = @tool.call(
      date: Date.today.to_s,
      description: "Zero amount",
      entries: entries
    )

    assert_not result[:success]
    assert_match(/amount must be a positive number/, result[:error])
  end

  test "returns error for missing description" do
    entries = [
      { account_id: accounts(:groceries).id, amount: 5000, entry_type: "debit" },
      { account_id: accounts(:hdfc_bank).id, amount: 5000, entry_type: "credit" }
    ]

    result = @tool.call(
      date: Date.today.to_s,
      description: "",
      entries: entries
    )

    assert_not result[:success]
    assert_match(/Description can't be blank/, result[:error])
  end

  # ============================================
  # Database integrity tests
  # ============================================

  test "actually creates transaction in database" do
    initial_count = Txn.count
    entries = [
      { account_id: accounts(:groceries).id, amount: 7500, entry_type: "debit" },
      { account_id: accounts(:hdfc_bank).id, amount: 7500, entry_type: "credit" }
    ]

    @tool.call(
      date: Date.today.to_s,
      description: "DB test",
      entries: entries
    )

    assert_equal initial_count + 1, Txn.count
  end

  test "does not create transaction on validation failure" do
    initial_count = Txn.count
    entries = [
      { account_id: accounts(:groceries).id, amount: 5000, entry_type: "debit" },
      { account_id: accounts(:hdfc_bank).id, amount: 3000, entry_type: "credit" }
    ]

    @tool.call(
      date: Date.today.to_s,
      description: "Should fail",
      entries: entries
    )

    assert_equal initial_count, Txn.count
  end
end
