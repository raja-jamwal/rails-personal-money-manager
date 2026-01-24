# frozen_string_literal: true

require "test_helper"

class TxnTest < ActiveSupport::TestCase
  test "validates presence of date" do
    txn = Txn.new(description: "Test")
    assert_not txn.valid?
    assert_includes txn.errors[:date], "can't be blank"
  end

  test "validates presence of description" do
    txn = Txn.new(date: Date.today)
    assert_not txn.valid?
    assert_includes txn.errors[:description], "can't be blank"
  end

  test "saves valid transaction" do
    txn = Txn.new(date: Date.today, description: "Test transaction")
    assert txn.valid?
    assert txn.save
  end

  test "can have notes and metadata" do
    txn = Txn.create!(
      date: Date.today,
      description: "Test",
      notes: "Some notes",
      metadata: { source: "manual", category: "test" }
    )

    assert_equal "Some notes", txn.notes
    assert_equal({ "source" => "manual", "category" => "test" }, txn.metadata)
  end

  test "recent scope orders by date descending" do
    older = txns(:grocery_purchase)
    newer = txns(:coffee_expense)

    recent = Txn.recent.to_a
    assert recent.index(newer) < recent.index(older)
  end

  test "by_date_range scope filters by date" do
    start_date = Date.today - 4.days
    end_date = Date.today - 2.days

    results = Txn.by_date_range(start_date, end_date)
    assert_includes results, txns(:grocery_purchase)
    assert_not_includes results, txns(:salary_credit)
    assert_not_includes results, txns(:coffee_expense)
  end

  test "total_debits returns sum of debit entries" do
    txn = txns(:salary_credit)
    assert_equal 10000000, txn.total_debits
  end

  test "total_credits returns sum of credit entries" do
    txn = txns(:salary_credit)
    assert_equal 10000000, txn.total_credits
  end

  test "balanced? returns true when debits equal credits" do
    txn = txns(:salary_credit)
    assert txn.balanced?
  end

  test "amount returns total of debits" do
    txn = txns(:salary_credit)
    assert_equal 10000000, txn.amount
  end

  test "formatted_amount returns properly formatted string" do
    txn = txns(:salary_credit)
    assert_equal "INR 100000.00", txn.formatted_amount
  end

  test "entries_must_balance validation" do
    txn = Txn.new(date: Date.today, description: "Unbalanced")
    txn.entries.build(account: accounts(:hdfc_bank), amount: 10000, entry_type: "debit")
    txn.entries.build(account: accounts(:salary), amount: 5000, entry_type: "credit")

    assert_not txn.valid?
    assert_includes txn.errors[:base], "Transaction does not balance. Debits: 10000, Credits: 5000"
  end

  test "must_have_at_least_two_entries validation" do
    txn = Txn.new(date: Date.today, description: "Single entry")
    txn.entries.build(account: accounts(:hdfc_bank), amount: 10000, entry_type: "debit")

    assert_not txn.valid?
    assert_includes txn.errors[:base], "Transaction must have at least 2 entries"
  end

  test "valid transaction with balanced entries saves successfully" do
    txn = Txn.new(date: Date.today, description: "Balanced transaction")
    txn.entries.build(account: accounts(:hdfc_bank), amount: 50000, entry_type: "debit")
    txn.entries.build(account: accounts(:salary), amount: 50000, entry_type: "credit")

    assert txn.save
    assert_equal 2, txn.entries.count
  end

  test "destroys entries when transaction is destroyed" do
    txn = Txn.create!(date: Date.today, description: "To be deleted")
    txn.entries.create!(account: accounts(:hdfc_bank), amount: 1000, entry_type: "debit")
    txn.entries.create!(account: accounts(:salary), amount: 1000, entry_type: "credit")

    entry_ids = txn.entries.pluck(:id)
    txn.destroy

    entry_ids.each do |id|
      assert_nil TransactionEntry.find_by(id: id)
    end
  end
end
