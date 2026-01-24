# frozen_string_literal: true

require "test_helper"

class TransactionEntryTest < ActiveSupport::TestCase
  test "validates presence of amount" do
    entry = TransactionEntry.new(
      txn: txns(:salary_credit),
      account: accounts(:hdfc_bank),
      entry_type: "debit"
    )
    assert_not entry.valid?
    assert_includes entry.errors[:amount], "can't be blank"
  end

  test "validates amount is greater than zero" do
    entry = TransactionEntry.new(
      txn: txns(:salary_credit),
      account: accounts(:hdfc_bank),
      amount: 0,
      entry_type: "debit"
    )
    assert_not entry.valid?
    assert_includes entry.errors[:amount], "must be greater than 0"
  end

  test "validates presence of entry_type" do
    entry = TransactionEntry.new(
      txn: txns(:salary_credit),
      account: accounts(:hdfc_bank),
      amount: 1000
    )
    assert_not entry.valid?
    assert_includes entry.errors[:entry_type], "can't be blank"
  end

  test "validates entry_type is debit or credit" do
    entry = TransactionEntry.new(
      txn: txns(:salary_credit),
      account: accounts(:hdfc_bank),
      amount: 1000,
      entry_type: "invalid"
    )
    assert_not entry.valid?
    assert_includes entry.errors[:entry_type], "is not included in the list"
  end

  test "debit? returns true for debit entries" do
    entry = transaction_entries(:salary_bank_debit)
    assert entry.debit?
    assert_not entry.credit?
  end

  test "credit? returns true for credit entries" do
    entry = transaction_entries(:salary_income_credit)
    assert entry.credit?
    assert_not entry.debit?
  end

  test "debits scope returns only debit entries" do
    debits = TransactionEntry.debits
    assert_includes debits, transaction_entries(:salary_bank_debit)
    assert_not_includes debits, transaction_entries(:salary_income_credit)
  end

  test "credits scope returns only credit entries" do
    credits = TransactionEntry.credits
    assert_includes credits, transaction_entries(:salary_income_credit)
    assert_not_includes credits, transaction_entries(:salary_bank_debit)
  end

  test "for_account scope filters by account" do
    hdfc = accounts(:hdfc_bank)
    entries = TransactionEntry.for_account(hdfc.id)

    assert_includes entries, transaction_entries(:salary_bank_debit)
    assert_includes entries, transaction_entries(:grocery_bank_credit)
    assert_not_includes entries, transaction_entries(:coffee_cash_credit)
  end

  test "formatted_amount returns properly formatted string" do
    entry = transaction_entries(:salary_bank_debit)
    assert_equal "INR 100000.00", entry.formatted_amount
  end

  test "balance_effect returns positive for debit on debit-balance account" do
    # HDFC is an asset account (debit normal), so debit increases balance
    entry = transaction_entries(:salary_bank_debit)
    assert_equal 10000000, entry.balance_effect
  end

  test "balance_effect returns negative for credit on debit-balance account" do
    # HDFC is an asset account (debit normal), so credit decreases balance
    entry = transaction_entries(:grocery_bank_credit)
    assert_equal(-150000, entry.balance_effect)
  end

  test "balance_effect returns positive for credit on credit-balance account" do
    # Salary is an income account (credit normal), so credit increases balance
    entry = transaction_entries(:salary_income_credit)
    assert_equal 10000000, entry.balance_effect
  end

  test "balance_effect returns negative for debit on credit-balance account" do
    # Groceries is an expense account (debit normal), but let's test with income
    # Creating a debit entry on salary (income account)
    entry = TransactionEntry.new(
      txn: txns(:salary_credit),
      account: accounts(:salary),
      amount: 5000,
      entry_type: "debit"
    )
    assert_equal(-5000, entry.balance_effect)
  end
end
