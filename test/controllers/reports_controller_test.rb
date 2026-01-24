# frozen_string_literal: true

require "test_helper"

class ReportsControllerTest < ActionDispatch::IntegrationTest
  setup do
    # Create account types
    @asset_type = AccountType.find_or_create_by!(name: AccountType::ASSET)
    @liability_type = AccountType.find_or_create_by!(name: AccountType::LIABILITY)
    @income_type = AccountType.find_or_create_by!(name: AccountType::INCOME)
    @expense_type = AccountType.find_or_create_by!(name: AccountType::EXPENSE)
    @equity_type = AccountType.find_or_create_by!(name: AccountType::EQUITY)

    # Create test accounts
    @cash = Account.create!(name: "Cash", account_type: @asset_type, currency: "INR")
    @salary = Account.create!(name: "Salary", account_type: @income_type, currency: "INR")
    @food = Account.create!(name: "Food", account_type: @expense_type, currency: "INR")
  end

  test "should get index" do
    get reports_url
    assert_response :success
    assert_select "h1", "Financial Reports"
  end

  test "should get balance_sheet" do
    get balance_sheet_reports_url
    assert_response :success
    assert_select "h1", "Balance Sheet"
  end

  test "should get income_statement" do
    get income_statement_reports_url
    assert_response :success
    assert_select "h1", "Income Statement"
  end

  test "should get income_statement with date range" do
    get income_statement_reports_url, params: {
      start_date: Date.current.beginning_of_month.to_s,
      end_date: Date.current.to_s
    }
    assert_response :success
    assert_select "h1", "Income Statement"
  end

  test "should get trial_balance" do
    get trial_balance_reports_url
    assert_response :success
    assert_select "h1", "Trial Balance"
  end

  test "should get account_summary without account" do
    get account_summary_reports_url
    assert_response :success
    assert_select "h1", "Account Summary"
    assert_select "h3", "Select an Account"
  end

  test "should get account_summary with account" do
    get account_summary_reports_url, params: { account_id: @cash.id }
    assert_response :success
    assert_select "h1", "Account Summary"
    assert_select "h2", @cash.name
  end

  test "should get account_summary with date range" do
    get account_summary_reports_url, params: {
      account_id: @cash.id,
      start_date: 1.month.ago.to_date.to_s,
      end_date: Date.current.to_s
    }
    assert_response :success
  end

  test "should handle invalid date gracefully" do
    get income_statement_reports_url, params: {
      start_date: "invalid-date",
      end_date: Date.current.to_s
    }
    assert_response :success
  end
end
