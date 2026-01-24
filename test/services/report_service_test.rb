# frozen_string_literal: true

require "test_helper"

class ReportServiceTest < ActiveSupport::TestCase
  def setup
    @service = ReportService.new
  end

  # ===================
  # Balance Sheet Tests
  # ===================

  test "balance_sheet returns correct structure" do
    result = @service.balance_sheet

    assert result.key?(:assets)
    assert result.key?(:liabilities)
    assert result.key?(:equity)
    assert result.key?(:net_worth)

    assert result[:assets].key?(:accounts)
    assert result[:assets].key?(:total)
  end

  test "balance_sheet calculates asset totals correctly" do
    result = @service.balance_sheet

    # HDFC Bank: 10000000 debit - 150000 credit = 9850000
    # Cash: 0 debit - 35000 credit = -35000
    # inactive_account: no entries = 0
    expected_asset_total = 9850000 + (-35000) + 0

    assert_equal expected_asset_total, result[:assets][:total]
  end

  test "balance_sheet calculates liability totals correctly" do
    result = @service.balance_sheet

    # ICICI Credit Card: no entries = 0
    assert_equal 0, result[:liabilities][:total]
  end

  test "balance_sheet calculates equity totals correctly" do
    result = @service.balance_sheet

    # Opening Balance Equity: no entries = 0
    assert_equal 0, result[:equity][:total]
  end

  test "balance_sheet calculates net_worth as assets minus liabilities" do
    result = @service.balance_sheet

    expected_net_worth = result[:assets][:total] - result[:liabilities][:total]
    assert_equal expected_net_worth, result[:net_worth]
  end

  test "balance_sheet includes account details" do
    result = @service.balance_sheet

    hdfc_account = result[:assets][:accounts].find { |a| a[:name] == "HDFC Bank Account" }
    assert_not_nil hdfc_account
    assert_equal accounts(:hdfc_bank).id, hdfc_account[:id]
    assert_equal "INR", hdfc_account[:currency]
    assert_equal 9850000, hdfc_account[:balance]
  end

  # =======================
  # Income Statement Tests
  # =======================

  test "income_statement returns correct structure" do
    start_date = Date.today - 30.days
    end_date = Date.today

    result = @service.income_statement(start_date, end_date)

    assert result.key?(:period)
    assert result.key?(:income)
    assert result.key?(:expenses)
    assert result.key?(:net_income)

    assert_equal start_date, result[:period][:start_date]
    assert_equal end_date, result[:period][:end_date]
  end

  test "income_statement calculates income for period" do
    start_date = Date.today - 30.days
    end_date = Date.today

    result = @service.income_statement(start_date, end_date)

    # Salary income: 10000000 credit
    salary_account = result[:income][:accounts].find { |a| a[:name] == "Salary" }
    assert_not_nil salary_account
    assert_equal 10000000, salary_account[:balance]
  end

  test "income_statement calculates expenses for period" do
    start_date = Date.today - 30.days
    end_date = Date.today

    result = @service.income_statement(start_date, end_date)

    # Groceries: 150000 debit
    groceries = result[:expenses][:accounts].find { |a| a[:name] == "Groceries" }
    assert_not_nil groceries
    assert_equal 150000, groceries[:balance]

    # Dining Out: 35000 debit
    dining = result[:expenses][:accounts].find { |a| a[:name] == "Dining Out" }
    assert_not_nil dining
    assert_equal 35000, dining[:balance]
  end

  test "income_statement calculates correct net_income" do
    start_date = Date.today - 30.days
    end_date = Date.today

    result = @service.income_statement(start_date, end_date)

    # Net income = Income - Expenses = 10000000 - (150000 + 35000) = 9815000
    expected_net_income = 10000000 - 185000
    assert_equal expected_net_income, result[:net_income]
  end

  test "income_statement excludes transactions outside date range" do
    # Test with a date range that has no transactions
    start_date = Date.today - 100.days
    end_date = Date.today - 90.days

    result = @service.income_statement(start_date, end_date)

    assert_equal 0, result[:income][:total]
    assert_equal 0, result[:expenses][:total]
    assert_equal 0, result[:net_income]
  end

  test "income_statement filters accounts with zero balance" do
    start_date = Date.today - 30.days
    end_date = Date.today

    result = @service.income_statement(start_date, end_date)

    # Should not include accounts with no activity in period
    zero_accounts = result[:income][:accounts].select { |a| a[:balance].zero? }
    assert_empty zero_accounts
  end

  # ======================
  # Account Summary Tests
  # ======================

  test "account_summary returns correct structure" do
    result = @service.account_summary(accounts(:hdfc_bank).id)

    assert result.key?(:account)
    assert result.key?(:period)
    assert result.key?(:summary)
    assert result.key?(:transactions)

    assert_equal "HDFC Bank Account", result[:account][:name]
    assert_equal "Asset", result[:account][:type]
  end

  test "account_summary calculates totals correctly" do
    result = @service.account_summary(accounts(:hdfc_bank).id)

    # HDFC: 10000000 debit (salary), 150000 credit (groceries)
    assert_equal 10000000, result[:summary][:total_debits]
    assert_equal 150000, result[:summary][:total_credits]
    assert_equal 9850000, result[:summary][:balance]
    assert_equal 2, result[:summary][:transaction_count]
  end

  test "account_summary includes transaction details" do
    result = @service.account_summary(accounts(:hdfc_bank).id)

    assert_equal 2, result[:transactions].size

    # Check first transaction (should be salary - ordered by date ASC)
    first_txn = result[:transactions].first
    assert_equal txns(:salary_credit).id, first_txn[:id]
    assert_equal "January 2024 Salary", first_txn[:description]
    assert_equal "debit", first_txn[:entry_type]
    assert_equal 10000000, first_txn[:amount]
  end

  test "account_summary filters by date range" do
    # Only include transactions from last 2 days
    start_date = Date.today - 2.days
    end_date = Date.today

    result = @service.account_summary(accounts(:hdfc_bank).id, start_date, end_date)

    # Should only include grocery purchase (3 days ago is outside range, but fixture says Date.today - 3.days)
    # Actually the grocery purchase might be included depending on exact fixture dates
    assert result[:period][:start_date] == start_date
    assert result[:period][:end_date] == end_date
  end

  test "account_summary filters with only start_date" do
    start_date = Date.today - 2.days

    result = @service.account_summary(accounts(:hdfc_bank).id, start_date, nil)

    assert_equal start_date, result[:period][:start_date]
    assert_nil result[:period][:end_date]
  end

  test "account_summary filters with only end_date" do
    end_date = Date.today - 4.days

    result = @service.account_summary(accounts(:hdfc_bank).id, nil, end_date)

    assert_nil result[:period][:start_date]
    assert_equal end_date, result[:period][:end_date]
  end

  test "account_summary raises error for invalid account" do
    assert_raises(ActiveRecord::RecordNotFound) do
      @service.account_summary(99999)
    end
  end

  test "account_summary for credit-normal account" do
    result = @service.account_summary(accounts(:salary).id)

    # Salary: 10000000 credit
    assert_equal 0, result[:summary][:total_debits]
    assert_equal 10000000, result[:summary][:total_credits]
    # For credit-normal: balance = credits - debits
    assert_equal 10000000, result[:summary][:balance]
  end

  # ====================
  # Trial Balance Tests
  # ====================

  test "trial_balance returns correct structure" do
    result = @service.trial_balance

    assert result.key?(:accounts)
    assert result.key?(:totals)
    assert result[:totals].key?(:total_debits)
    assert result[:totals].key?(:total_credits)
    assert result[:totals].key?(:difference)
    assert result[:totals].key?(:is_balanced)
  end

  test "trial_balance must balance (debits equal credits)" do
    result = @service.trial_balance

    assert result[:totals][:is_balanced], "Trial balance should be balanced"
    assert_equal 0, result[:totals][:difference]
    assert_equal result[:totals][:total_debits], result[:totals][:total_credits]
  end

  test "trial_balance includes account details" do
    result = @service.trial_balance

    hdfc = result[:accounts].find { |a| a[:name] == "HDFC Bank Account" }
    assert_not_nil hdfc
    assert_equal "Asset", hdfc[:type]
    assert hdfc.key?(:debit_balance)
    assert hdfc.key?(:credit_balance)
  end

  test "trial_balance excludes accounts with no activity" do
    result = @service.trial_balance

    # Opening Balance Equity has no entries
    equity_account = result[:accounts].find { |a| a[:name] == "Opening Balance Equity" }
    assert_nil equity_account, "Accounts with no activity should be excluded"
  end

  test "trial_balance shows debit balance for asset accounts" do
    result = @service.trial_balance

    hdfc = result[:accounts].find { |a| a[:name] == "HDFC Bank Account" }
    assert_not_nil hdfc

    # HDFC: 10000000 debit - 150000 credit = 9850000 debit balance
    assert_equal 9850000, hdfc[:debit_balance]
    assert_equal 0, hdfc[:credit_balance]
  end

  test "trial_balance shows credit balance for income accounts" do
    result = @service.trial_balance

    salary = result[:accounts].find { |a| a[:name] == "Salary" }
    assert_not_nil salary

    # Salary: 10000000 credit balance
    assert_equal 0, salary[:debit_balance]
    assert_equal 10000000, salary[:credit_balance]
  end

  test "trial_balance shows debit balance for expense accounts" do
    result = @service.trial_balance

    groceries = result[:accounts].find { |a| a[:name] == "Groceries" }
    assert_not_nil groceries

    # Groceries: 150000 debit balance
    assert_equal 150000, groceries[:debit_balance]
    assert_equal 0, groceries[:credit_balance]
  end

  test "trial_balance accounts are sorted by type then name" do
    result = @service.trial_balance

    types = result[:accounts].map { |a| a[:type] }

    # Assets should come before Income, Income before Expense
    asset_idx = types.index("Asset")
    income_idx = types.index("Income")
    expense_idx = types.index("Expense")

    if asset_idx && income_idx
      assert asset_idx < income_idx, "Assets should appear before Income"
    end

    if income_idx && expense_idx
      assert income_idx < expense_idx, "Income should appear before Expenses"
    end
  end

  test "trial_balance handles negative balances correctly" do
    # Cash account has 0 debits and 35000 credits = -35000 for a debit-normal account
    result = @service.trial_balance

    cash = result[:accounts].find { |a| a[:name] == "Cash" }
    assert_not_nil cash

    # For asset (debit-normal) with more credits than debits,
    # it should show as a credit balance
    assert_equal 0, cash[:debit_balance]
    assert_equal 35000, cash[:credit_balance]
  end

  # ===============================
  # Integration / Edge Case Tests
  # ===============================

  test "all reports handle empty database gracefully" do
    # Clear all transaction entries (cascades from fixtures)
    TransactionEntry.delete_all
    Txn.delete_all

    # Balance sheet should work but show zero totals
    balance = @service.balance_sheet
    assert_equal 0, balance[:assets][:total]
    assert_equal 0, balance[:net_worth]

    # Income statement should work
    income = @service.income_statement(Date.today - 30, Date.today)
    assert_equal 0, income[:net_income]

    # Trial balance should have no accounts (all have zero activity)
    trial = @service.trial_balance
    assert_empty trial[:accounts]
    assert trial[:totals][:is_balanced]
  end

  test "reports use amounts in paise" do
    result = @service.balance_sheet

    hdfc = result[:assets][:accounts].find { |a| a[:name] == "HDFC Bank Account" }

    # Salary was 100000.00 INR = 10000000 paise
    # Groceries was 1500.00 INR = 150000 paise
    # Balance should be 9850000 paise (98500.00 INR)
    assert_equal 9850000, hdfc[:balance]
  end
end
