# frozen_string_literal: true

require "test_helper"

class ListTransactionsToolTest < ActiveSupport::TestCase
  def setup
    @tool = ListTransactionsTool.new
  end

  # ============================================
  # Basic functionality tests
  # ============================================

  test "returns all transactions when no filters provided" do
    result = @tool.call

    assert result[:success]
    assert_kind_of Array, result[:transactions]
    assert result[:transactions].size >= 3
    assert_equal result[:transactions].size, result[:count]
    assert_empty result[:filters]
  end

  test "transactions are ordered by date descending" do
    result = @tool.call

    dates = result[:transactions].map { |t| Date.parse(t[:date]) }
    assert_equal dates, dates.sort.reverse
  end

  test "each transaction includes expected fields" do
    result = @tool.call

    transaction = result[:transactions].first
    assert transaction.key?(:id)
    assert transaction.key?(:date)
    assert transaction.key?(:description)
    assert transaction.key?(:entries)
    assert transaction.key?(:amount)
    assert transaction.key?(:formatted_amount)
  end

  # ============================================
  # Date filtering tests
  # ============================================

  test "filters by start_date" do
    start_date = (Date.today - 4.days).to_s

    result = @tool.call(start_date: start_date)

    assert result[:success]
    assert_equal start_date, result[:filters][:start_date]
    result[:transactions].each do |txn|
      assert Date.parse(txn[:date]) >= Date.parse(start_date)
    end
  end

  test "filters by end_date" do
    end_date = (Date.today - 2.days).to_s

    result = @tool.call(end_date: end_date)

    assert result[:success]
    assert_equal end_date, result[:filters][:end_date]
    result[:transactions].each do |txn|
      assert Date.parse(txn[:date]) <= Date.parse(end_date)
    end
  end

  test "filters by date range" do
    start_date = (Date.today - 4.days).to_s
    end_date = (Date.today - 2.days).to_s

    result = @tool.call(start_date: start_date, end_date: end_date)

    assert result[:success]
    result[:transactions].each do |txn|
      txn_date = Date.parse(txn[:date])
      assert txn_date >= Date.parse(start_date)
      assert txn_date <= Date.parse(end_date)
    end
  end

  # ============================================
  # Account filtering tests
  # ============================================

  test "filters by account_id" do
    hdfc_account = accounts(:hdfc_bank)

    result = @tool.call(account_id: hdfc_account.id)

    assert result[:success]
    assert_equal hdfc_account.id, result[:filters][:account_id]

    # Each transaction should have an entry for this account
    result[:transactions].each do |txn|
      account_ids = txn[:entries].map { |e| e[:account_id] }
      assert_includes account_ids, hdfc_account.id
    end
  end

  test "combines date range and account_id filters" do
    hdfc_account = accounts(:hdfc_bank)
    start_date = (Date.today - 4.days).to_s
    end_date = Date.today.to_s

    result = @tool.call(
      account_id: hdfc_account.id,
      start_date: start_date,
      end_date: end_date
    )

    assert result[:success]

    result[:transactions].each do |txn|
      txn_date = Date.parse(txn[:date])
      assert txn_date >= Date.parse(start_date)
      assert txn_date <= Date.parse(end_date)

      account_ids = txn[:entries].map { |e| e[:account_id] }
      assert_includes account_ids, hdfc_account.id
    end
  end

  # ============================================
  # Error handling tests
  # ============================================

  test "returns error for invalid start_date format" do
    result = @tool.call(start_date: "invalid-date")

    assert_not result[:success]
    assert_match(/Invalid date format/, result[:error])
  end

  test "returns error for invalid end_date format" do
    result = @tool.call(end_date: "not-a-date")

    assert_not result[:success]
    assert_match(/Invalid date format/, result[:error])
  end

  test "returns empty list when no transactions match" do
    result = @tool.call(
      start_date: (Date.today + 100.years).to_s,
      end_date: (Date.today + 101.years).to_s
    )

    assert result[:success]
    assert_empty result[:transactions]
    assert_equal 0, result[:count]
  end
end
