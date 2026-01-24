# frozen_string_literal: true

require "test_helper"

class AccountTest < ActiveSupport::TestCase
  test "validates presence of name" do
    account = Account.new(account_type: account_types(:asset))
    assert_not account.valid?
    assert_includes account.errors[:name], "can't be blank"
  end

  test "validates presence of account_type" do
    account = Account.new(name: "Test")
    assert_not account.valid?
    assert_includes account.errors[:account_type], "must exist"
  end

  test "defaults currency to INR" do
    account = Account.new(name: "Test", account_type: account_types(:asset))
    assert_equal "INR", account.currency
  end

  test "defaults is_active to true" do
    account = Account.new(name: "Test", account_type: account_types(:asset))
    assert account.is_active
  end

  test "active scope returns only active accounts" do
    active = accounts(:hdfc_bank)
    inactive = accounts(:inactive_account)

    active_accounts = Account.active
    assert_includes active_accounts, active
    assert_not_includes active_accounts, inactive
  end

  test "inactive scope returns only inactive accounts" do
    active = accounts(:hdfc_bank)
    inactive = accounts(:inactive_account)

    inactive_accounts = Account.inactive
    assert_includes inactive_accounts, inactive
    assert_not_includes inactive_accounts, active
  end

  test "assets scope returns only asset accounts" do
    hdfc = accounts(:hdfc_bank)
    salary = accounts(:salary)

    assets = Account.assets
    assert_includes assets, hdfc
    assert_not_includes assets, salary
  end

  test "liabilities scope returns only liability accounts" do
    credit_card = accounts(:icici_credit_card)
    hdfc = accounts(:hdfc_bank)

    liabilities = Account.liabilities
    assert_includes liabilities, credit_card
    assert_not_includes liabilities, hdfc
  end

  test "income scope returns only income accounts" do
    salary = accounts(:salary)
    groceries = accounts(:groceries)

    incomes = Account.income
    assert_includes incomes, salary
    assert_not_includes incomes, groceries
  end

  test "expenses scope returns only expense accounts" do
    groceries = accounts(:groceries)
    salary = accounts(:salary)

    expenses = Account.expenses
    assert_includes expenses, groceries
    assert_not_includes expenses, salary
  end

  test "balance returns 0 for account with no entries" do
    # Use opening_balance_equity which has no transaction entries in fixtures
    account = accounts(:opening_balance_equity)
    assert_equal 0, account.balance
  end

  test "formatted_balance returns properly formatted string" do
    account = accounts(:opening_balance_equity)
    assert_equal "INR 0.00", account.formatted_balance
  end

  test "balance calculation for asset account with entries" do
    # HDFC bank has: 10000000 debit (salary), 150000 credit (groceries)
    # For asset (debit-normal): balance = debits - credits = 10000000 - 150000 = 9850000
    account = accounts(:hdfc_bank)
    assert_equal 9850000, account.balance
    assert_equal "INR 98500.00", account.formatted_balance
  end

  test "debit_balance? delegates to account_type" do
    asset_account = accounts(:hdfc_bank)
    income_account = accounts(:salary)

    assert asset_account.debit_balance?
    assert_not income_account.debit_balance?
  end

  test "credit_balance? delegates to account_type" do
    income_account = accounts(:salary)
    asset_account = accounts(:hdfc_bank)

    assert income_account.credit_balance?
    assert_not asset_account.credit_balance?
  end
end
