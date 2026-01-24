# frozen_string_literal: true

require "test_helper"

class DeleteTransactionToolTest < ActiveSupport::TestCase
  def setup
    @tool = DeleteTransactionTool.new
  end

  # ============================================
  # Success tests
  # ============================================

  test "deletes transaction successfully" do
    # Create a transaction specifically for deletion
    txn = Txn.create!(date: Date.today, description: "To be deleted")
    txn.entries.create!(account: accounts(:hdfc_bank), amount: 1000, entry_type: "debit")
    txn.entries.create!(account: accounts(:salary), amount: 1000, entry_type: "credit")
    txn_id = txn.id

    result = @tool.call(id: txn_id)

    assert result[:success]
    assert_equal "Transaction #{txn_id} deleted successfully", result[:message]
  end

  test "removes transaction from database" do
    txn = Txn.create!(date: Date.today, description: "Delete me")
    txn.entries.create!(account: accounts(:hdfc_bank), amount: 2000, entry_type: "debit")
    txn.entries.create!(account: accounts(:salary), amount: 2000, entry_type: "credit")
    txn_id = txn.id

    @tool.call(id: txn_id)

    assert_nil Txn.find_by(id: txn_id)
  end

  test "also deletes associated entries" do
    txn = Txn.create!(date: Date.today, description: "Delete with entries")
    entry1 = txn.entries.create!(account: accounts(:hdfc_bank), amount: 3000, entry_type: "debit")
    entry2 = txn.entries.create!(account: accounts(:salary), amount: 3000, entry_type: "credit")

    @tool.call(id: txn.id)

    assert_nil TransactionEntry.find_by(id: entry1.id)
    assert_nil TransactionEntry.find_by(id: entry2.id)
  end

  # ============================================
  # Error handling tests
  # ============================================

  test "returns error for non-existent transaction" do
    result = @tool.call(id: 999999)

    assert_not result[:success]
    assert_match(/not found/, result[:error])
  end

  test "does not affect other transactions" do
    # Create two transactions
    txn1 = Txn.create!(date: Date.today, description: "Keep this one")
    txn1.entries.create!(account: accounts(:hdfc_bank), amount: 1000, entry_type: "debit")
    txn1.entries.create!(account: accounts(:salary), amount: 1000, entry_type: "credit")

    txn2 = Txn.create!(date: Date.today, description: "Delete this one")
    txn2.entries.create!(account: accounts(:hdfc_bank), amount: 2000, entry_type: "debit")
    txn2.entries.create!(account: accounts(:salary), amount: 2000, entry_type: "credit")

    @tool.call(id: txn2.id)

    assert_not_nil Txn.find_by(id: txn1.id)
    assert_nil Txn.find_by(id: txn2.id)
  end
end
