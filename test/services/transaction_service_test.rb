# frozen_string_literal: true

require "test_helper"

class TransactionServiceTest < ActiveSupport::TestCase
  def setup
    @service = TransactionService.new
  end

  # ============================================
  # list_transactions tests
  # ============================================

  test "list_transactions returns all transactions ordered by date descending" do
    transactions = @service.list_transactions

    assert_kind_of ActiveRecord::Relation, transactions
    assert transactions.count >= 3

    # Verify ordering (newest first)
    dates = transactions.map(&:date)
    assert_equal dates, dates.sort.reverse
  end

  test "list_transactions filters by start_date" do
    start_date = Date.today - 4.days

    transactions = @service.list_transactions(start_date: start_date)

    transactions.each do |txn|
      assert txn.date >= start_date, "Transaction date #{txn.date} should be >= #{start_date}"
    end
  end

  test "list_transactions filters by end_date" do
    end_date = Date.today - 2.days

    transactions = @service.list_transactions(end_date: end_date)

    transactions.each do |txn|
      assert txn.date <= end_date, "Transaction date #{txn.date} should be <= #{end_date}"
    end
  end

  test "list_transactions filters by date range" do
    start_date = Date.today - 4.days
    end_date = Date.today - 2.days

    transactions = @service.list_transactions(start_date: start_date, end_date: end_date)

    transactions.each do |txn|
      assert txn.date >= start_date
      assert txn.date <= end_date
    end

    assert_includes transactions, txns(:grocery_purchase)
    assert_not_includes transactions, txns(:salary_credit)
    assert_not_includes transactions, txns(:coffee_expense)
  end

  test "list_transactions filters by account_id" do
    hdfc_account = accounts(:hdfc_bank)

    transactions = @service.list_transactions(account_id: hdfc_account.id)

    transactions.each do |txn|
      account_ids = txn.entries.map(&:account_id)
      assert_includes account_ids, hdfc_account.id
    end

    # HDFC is involved in salary and grocery transactions
    assert_includes transactions, txns(:salary_credit)
    assert_includes transactions, txns(:grocery_purchase)
    assert_not_includes transactions, txns(:coffee_expense)
  end

  test "list_transactions combines date range and account_id filters" do
    hdfc_account = accounts(:hdfc_bank)
    start_date = Date.today - 4.days
    end_date = Date.today

    transactions = @service.list_transactions(
      account_id: hdfc_account.id,
      start_date: start_date,
      end_date: end_date
    )

    # Should include grocery (within range, has HDFC)
    # Should not include salary (outside range)
    assert_includes transactions, txns(:grocery_purchase)
    assert_not_includes transactions, txns(:salary_credit)
  end

  test "list_transactions returns empty when no matches" do
    transactions = @service.list_transactions(
      start_date: Date.today + 100.years,
      end_date: Date.today + 101.years
    )

    assert_empty transactions
  end

  # ============================================
  # get_transaction tests
  # ============================================

  test "get_transaction returns transaction with entries" do
    txn = @service.get_transaction(txns(:salary_credit).id)

    assert_equal txns(:salary_credit), txn
    assert txn.entries.loaded?
    assert_equal 2, txn.entries.size
  end

  test "get_transaction raises NotFoundError for non-existent id" do
    error = assert_raises(TransactionService::NotFoundError) do
      @service.get_transaction(999999)
    end

    assert_match(/Transaction with id 999999 not found/, error.message)
  end

  test "get_transaction loads account associations" do
    txn = @service.get_transaction(txns(:salary_credit).id)

    # Entries should have accounts loaded
    txn.entries.each do |entry|
      assert entry.association(:account).loaded?
    end
  end

  # ============================================
  # create_transaction tests
  # ============================================

  test "create_transaction creates valid transaction with entries" do
    params = {
      date: Date.today,
      description: "Test purchase",
      notes: "Testing notes",
      metadata: { source: "test" },
      entries: [
        { account_id: accounts(:groceries).id, amount: 10000, entry_type: "debit" },
        { account_id: accounts(:hdfc_bank).id, amount: 10000, entry_type: "credit" }
      ]
    }

    txn = @service.create_transaction(params)

    assert_not_nil txn.id
    assert_equal Date.today, txn.date
    assert_equal "Test purchase", txn.description
    assert_equal "Testing notes", txn.notes
    assert_equal({ "source" => "test" }, txn.metadata)
    assert_equal 2, txn.entries.count
    assert txn.balanced?
  end

  test "create_transaction creates transaction with multiple entries" do
    # Split payment scenario: paying 60% from bank, 40% cash
    params = {
      date: Date.today,
      description: "Split payment",
      entries: [
        { account_id: accounts(:dining).id, amount: 10000, entry_type: "debit" },
        { account_id: accounts(:hdfc_bank).id, amount: 6000, entry_type: "credit" },
        { account_id: accounts(:cash).id, amount: 4000, entry_type: "credit" }
      ]
    }

    txn = @service.create_transaction(params)

    assert_equal 3, txn.entries.count
    assert_equal 10000, txn.total_debits
    assert_equal 10000, txn.total_credits
    assert txn.balanced?
  end

  test "create_transaction with reference_number" do
    params = {
      date: Date.today,
      description: "With reference",
      reference_number: "REF123",
      entries: [
        { account_id: accounts(:hdfc_bank).id, amount: 5000, entry_type: "debit" },
        { account_id: accounts(:salary).id, amount: 5000, entry_type: "credit" }
      ]
    }

    txn = @service.create_transaction(params)

    assert_equal "REF123", txn.reference_number
  end

  test "create_transaction raises ValidationError when entries is nil" do
    params = {
      date: Date.today,
      description: "No entries"
    }

    error = assert_raises(TransactionService::ValidationError) do
      @service.create_transaction(params)
    end

    assert_match(/Entries must be an array/, error.message)
  end

  test "create_transaction raises ValidationError when entries is empty" do
    params = {
      date: Date.today,
      description: "Empty entries",
      entries: []
    }

    error = assert_raises(TransactionService::ValidationError) do
      @service.create_transaction(params)
    end

    assert_match(/Entries must be an array with at least 2 entries/, error.message)
  end

  test "create_transaction raises ValidationError with only one entry" do
    params = {
      date: Date.today,
      description: "Single entry",
      entries: [
        { account_id: accounts(:hdfc_bank).id, amount: 10000, entry_type: "debit" }
      ]
    }

    error = assert_raises(TransactionService::ValidationError) do
      @service.create_transaction(params)
    end

    assert_match(/at least 2 entries/, error.message)
  end

  test "create_transaction raises ValidationError when unbalanced" do
    params = {
      date: Date.today,
      description: "Unbalanced",
      entries: [
        { account_id: accounts(:groceries).id, amount: 10000, entry_type: "debit" },
        { account_id: accounts(:hdfc_bank).id, amount: 5000, entry_type: "credit" }
      ]
    }

    error = assert_raises(TransactionService::ValidationError) do
      @service.create_transaction(params)
    end

    assert_match(/does not balance/, error.message)
    assert_match(/Debits: 10000, Credits: 5000/, error.message)
  end

  test "create_transaction raises ValidationError when entry missing account_id" do
    params = {
      date: Date.today,
      description: "Missing account",
      entries: [
        { amount: 10000, entry_type: "debit" },
        { account_id: accounts(:hdfc_bank).id, amount: 10000, entry_type: "credit" }
      ]
    }

    error = assert_raises(TransactionService::ValidationError) do
      @service.create_transaction(params)
    end

    assert_match(/Entry 1: account_id is required/, error.message)
  end

  test "create_transaction raises ValidationError when entry has invalid amount" do
    params = {
      date: Date.today,
      description: "Invalid amount",
      entries: [
        { account_id: accounts(:groceries).id, amount: 0, entry_type: "debit" },
        { account_id: accounts(:hdfc_bank).id, amount: 10000, entry_type: "credit" }
      ]
    }

    error = assert_raises(TransactionService::ValidationError) do
      @service.create_transaction(params)
    end

    assert_match(/Entry 1: amount must be a positive number/, error.message)
  end

  test "create_transaction raises ValidationError when entry has invalid entry_type" do
    params = {
      date: Date.today,
      description: "Invalid type",
      entries: [
        { account_id: accounts(:groceries).id, amount: 10000, entry_type: "invalid" },
        { account_id: accounts(:hdfc_bank).id, amount: 10000, entry_type: "credit" }
      ]
    }

    error = assert_raises(TransactionService::ValidationError) do
      @service.create_transaction(params)
    end

    assert_match(/Entry 1: entry_type must be 'debit' or 'credit'/, error.message)
  end

  test "create_transaction raises ValidationError when date is missing" do
    params = {
      description: "No date",
      entries: [
        { account_id: accounts(:groceries).id, amount: 10000, entry_type: "debit" },
        { account_id: accounts(:hdfc_bank).id, amount: 10000, entry_type: "credit" }
      ]
    }

    error = assert_raises(TransactionService::ValidationError) do
      @service.create_transaction(params)
    end

    assert_match(/Date can't be blank/, error.message)
  end

  test "create_transaction raises ValidationError when description is missing" do
    params = {
      date: Date.today,
      entries: [
        { account_id: accounts(:groceries).id, amount: 10000, entry_type: "debit" },
        { account_id: accounts(:hdfc_bank).id, amount: 10000, entry_type: "credit" }
      ]
    }

    error = assert_raises(TransactionService::ValidationError) do
      @service.create_transaction(params)
    end

    assert_match(/Description can't be blank/, error.message)
  end

  test "create_transaction is atomic - no transaction created on failure" do
    initial_count = Txn.count
    initial_entry_count = TransactionEntry.count

    params = {
      date: Date.today,
      # Missing description - will fail validation
      entries: [
        { account_id: accounts(:groceries).id, amount: 10000, entry_type: "debit" },
        { account_id: accounts(:hdfc_bank).id, amount: 10000, entry_type: "credit" }
      ]
    }

    assert_raises(TransactionService::ValidationError) do
      @service.create_transaction(params)
    end

    assert_equal initial_count, Txn.count
    assert_equal initial_entry_count, TransactionEntry.count
  end

  # ============================================
  # update_transaction tests
  # ============================================

  test "update_transaction updates description" do
    txn = txns(:grocery_purchase)
    original_date = txn.date

    updated = @service.update_transaction(txn.id, description: "Updated groceries")

    assert_equal "Updated groceries", updated.description
    assert_equal original_date, updated.date
  end

  test "update_transaction updates notes" do
    txn = txns(:coffee_expense)

    updated = @service.update_transaction(txn.id, notes: "Added new notes")

    assert_equal "Added new notes", updated.notes
  end

  test "update_transaction updates metadata" do
    txn = txns(:grocery_purchase)

    updated = @service.update_transaction(txn.id, metadata: { category: "food", updated: true })

    assert_equal({ "category" => "food", "updated" => true }, updated.metadata)
  end

  test "update_transaction updates date" do
    txn = txns(:grocery_purchase)
    new_date = Date.today - 10.days

    updated = @service.update_transaction(txn.id, date: new_date)

    assert_equal new_date, updated.date
  end

  test "update_transaction updates reference_number" do
    txn = txns(:grocery_purchase)

    updated = @service.update_transaction(txn.id, reference_number: "NEW-REF-001")

    assert_equal "NEW-REF-001", updated.reference_number
  end

  test "update_transaction ignores entries parameter" do
    txn = txns(:grocery_purchase)
    original_entry_count = txn.entries.count

    @service.update_transaction(txn.id, {
      description: "Updated",
      entries: [
        { account_id: accounts(:dining).id, amount: 99999, entry_type: "debit" }
      ]
    })

    txn.reload
    assert_equal original_entry_count, txn.entries.count
    assert_equal "Updated", txn.description
  end

  test "update_transaction raises NotFoundError for non-existent id" do
    error = assert_raises(TransactionService::NotFoundError) do
      @service.update_transaction(999999, description: "Updated")
    end

    assert_match(/not found/, error.message)
  end

  test "update_transaction raises ValidationError for invalid data" do
    txn = txns(:grocery_purchase)

    error = assert_raises(TransactionService::ValidationError) do
      @service.update_transaction(txn.id, description: "")
    end

    assert_match(/Description can't be blank/, error.message)
  end

  test "update_transaction with multiple fields" do
    txn = txns(:grocery_purchase)

    updated = @service.update_transaction(txn.id, {
      description: "New description",
      notes: "New notes",
      metadata: { key: "value" }
    })

    assert_equal "New description", updated.description
    assert_equal "New notes", updated.notes
    assert_equal({ "key" => "value" }, updated.metadata)
  end

  # ============================================
  # delete_transaction tests
  # ============================================

  test "delete_transaction deletes transaction and returns true" do
    # Create a transaction specifically for deletion
    txn = Txn.create!(date: Date.today, description: "To be deleted")
    txn.entries.create!(account: accounts(:hdfc_bank), amount: 1000, entry_type: "debit")
    txn.entries.create!(account: accounts(:salary), amount: 1000, entry_type: "credit")
    txn_id = txn.id

    result = @service.delete_transaction(txn_id)

    assert_equal true, result
    assert_nil Txn.find_by(id: txn_id)
  end

  test "delete_transaction also deletes associated entries" do
    txn = Txn.create!(date: Date.today, description: "To be deleted")
    entry1 = txn.entries.create!(account: accounts(:hdfc_bank), amount: 2000, entry_type: "debit")
    entry2 = txn.entries.create!(account: accounts(:salary), amount: 2000, entry_type: "credit")

    @service.delete_transaction(txn.id)

    assert_nil TransactionEntry.find_by(id: entry1.id)
    assert_nil TransactionEntry.find_by(id: entry2.id)
  end

  test "delete_transaction raises NotFoundError for non-existent id" do
    error = assert_raises(TransactionService::NotFoundError) do
      @service.delete_transaction(999999)
    end

    assert_match(/not found/, error.message)
  end

  # ============================================
  # get_entries_for_account tests
  # ============================================

  test "get_entries_for_account returns entries for account" do
    hdfc_account = accounts(:hdfc_bank)

    entries = @service.get_entries_for_account(hdfc_account.id)

    assert_not_empty entries
    entries.each do |entry|
      assert_equal hdfc_account.id, entry.account_id
    end
  end

  test "get_entries_for_account orders by transaction date descending" do
    hdfc_account = accounts(:hdfc_bank)

    entries = @service.get_entries_for_account(hdfc_account.id)

    dates = entries.map { |e| e.txn.date }
    assert_equal dates, dates.sort.reverse
  end

  test "get_entries_for_account loads transaction association" do
    hdfc_account = accounts(:hdfc_bank)

    entries = @service.get_entries_for_account(hdfc_account.id)

    entries.each do |entry|
      assert entry.association(:txn).loaded?
    end
  end

  test "get_entries_for_account filters by date range" do
    hdfc_account = accounts(:hdfc_bank)
    date_range = (Date.today - 4.days)..(Date.today - 2.days)

    entries = @service.get_entries_for_account(hdfc_account.id, date_range)

    entries.each do |entry|
      assert date_range.cover?(entry.txn.date)
    end

    # Should include grocery (within range) but not salary (outside range)
    txn_ids = entries.map(&:txn_id).uniq
    assert_includes txn_ids, txns(:grocery_purchase).id
    assert_not_includes txn_ids, txns(:salary_credit).id
  end

  test "get_entries_for_account returns empty for account with no entries" do
    inactive_account = accounts(:inactive_account)

    entries = @service.get_entries_for_account(inactive_account.id)

    assert_empty entries
  end

  test "get_entries_for_account includes both debit and credit entries" do
    hdfc_account = accounts(:hdfc_bank)

    entries = @service.get_entries_for_account(hdfc_account.id)

    entry_types = entries.map(&:entry_type).uniq.sort
    assert_equal %w[credit debit], entry_types
  end

  test "get_entries_for_account returns correct entries for income account" do
    salary_account = accounts(:salary)

    entries = @service.get_entries_for_account(salary_account.id)

    assert_not_empty entries
    # Salary entries should be credits
    assert entries.all?(&:credit?)
  end

  test "get_entries_for_account returns correct entries for expense account" do
    groceries_account = accounts(:groceries)

    entries = @service.get_entries_for_account(groceries_account.id)

    assert_not_empty entries
    # Expense entries should be debits
    assert entries.all?(&:debit?)
  end
end
