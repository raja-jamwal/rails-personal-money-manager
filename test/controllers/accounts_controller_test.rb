# frozen_string_literal: true

require "test_helper"

class AccountsControllerTest < ActionDispatch::IntegrationTest
  setup do
    # Create account types if they don't exist
    @asset_type = AccountType.find_or_create_by!(name: 'Asset', normal_balance: 'debit')
    @liability_type = AccountType.find_or_create_by!(name: 'Liability', normal_balance: 'credit')
    @income_type = AccountType.find_or_create_by!(name: 'Income', normal_balance: 'credit')
    @expense_type = AccountType.find_or_create_by!(name: 'Expense', normal_balance: 'debit')
    @equity_type = AccountType.find_or_create_by!(name: 'Equity', normal_balance: 'credit')

    # Create a test account
    @account = Account.create!(
      name: 'Test Bank Account',
      description: 'Test account for testing',
      account_type: @asset_type,
      currency: 'INR',
      is_active: true
    )
  end

  test "should get index" do
    get accounts_url
    assert_response :success
    assert_select "h1", /Accounts/
  end

  test "should get new" do
    get new_account_url
    assert_response :success
    assert_select "h1", /Create New Account/
  end

  test "should create account" do
    assert_difference("Account.count") do
      post accounts_url, params: {
        account: {
          name: "New Savings Account",
          description: "My savings",
          account_type_id: @asset_type.id,
          currency: "INR",
          is_active: true
        }
      }
    end

    assert_redirected_to account_url(Account.last)
    follow_redirect!
    assert_select "h1", /New Savings Account/
  end

  test "should show account" do
    get account_url(@account)
    assert_response :success
    assert_select "h1", @account.name
  end

  test "should get edit" do
    get edit_account_url(@account)
    assert_response :success
    assert_select "h1", /Edit Account/
  end

  test "should update account" do
    patch account_url(@account), params: {
      account: {
        name: "Updated Account Name",
        description: "Updated description"
      }
    }
    assert_redirected_to account_url(@account)
    @account.reload
    assert_equal "Updated Account Name", @account.name
  end

  test "should deactivate account" do
    assert @account.is_active
    delete account_url(@account)
    assert_redirected_to accounts_url
    @account.reload
    assert_not @account.is_active
  end

  test "index should group accounts by type" do
    # Create accounts of different types
    expense_account = Account.create!(
      name: 'Groceries',
      account_type: @expense_type,
      currency: 'INR',
      is_active: true
    )

    income_account = Account.create!(
      name: 'Salary',
      account_type: @income_type,
      currency: 'INR',
      is_active: true
    )

    get accounts_url
    assert_response :success

    # Check that accounts are displayed
    assert_select "h3", @account.name
    assert_select "h3", expense_account.name
    assert_select "h3", income_account.name
  end

  test "index should show inactive accounts when requested" do
    @account.update!(is_active: false)

    get accounts_url
    assert_response :success
    # Account should not appear in active lists
    assert_select "h3", { text: @account.name, count: 0 }

    get accounts_url(show_inactive: 'true')
    assert_response :success
    # Account should appear in inactive section
    assert_select "h3", @account.name
  end

  test "should not create account with invalid params" do
    assert_no_difference("Account.count") do
      post accounts_url, params: {
        account: {
          name: "",
          account_type_id: nil
        }
      }
    end
    assert_response :unprocessable_entity
  end

  test "show should display recent transactions" do
    get account_url(@account)
    assert_response :success
    assert_select "h2", /Recent Transactions/
  end
end
