# frozen_string_literal: true

require "test_helper"

class TransactionsControllerTest < ActionDispatch::IntegrationTest
  setup do
    # Create account types if they don't exist
    @asset_type = AccountType.find_or_create_by!(name: 'Asset', normal_balance: 'debit')
    @expense_type = AccountType.find_or_create_by!(name: 'Expense', normal_balance: 'debit')
    @income_type = AccountType.find_or_create_by!(name: 'Income', normal_balance: 'credit')

    # Create test accounts
    @bank_account = Account.create!(
      name: 'Test Bank Account',
      account_type: @asset_type,
      currency: 'INR',
      is_active: true
    )

    @groceries_account = Account.create!(
      name: 'Groceries',
      account_type: @expense_type,
      currency: 'INR',
      is_active: true
    )

    @salary_account = Account.create!(
      name: 'Salary',
      account_type: @income_type,
      currency: 'INR',
      is_active: true
    )

    # Create a test transaction (expense: debit expense, credit asset)
    @transaction = Txn.create!(
      date: Date.current,
      description: 'Test grocery shopping',
      notes: 'Weekly groceries'
    )

    @transaction.entries.create!(
      account: @groceries_account,
      amount: 100000, # 1000 INR in paise
      entry_type: 'debit'
    )

    @transaction.entries.create!(
      account: @bank_account,
      amount: 100000,
      entry_type: 'credit'
    )
  end

  test "should get index" do
    get transactions_url
    assert_response :success
    assert_select "h1", /Transactions/
  end

  test "should get index with date filters" do
    get transactions_url, params: {
      start_date: Date.current - 7.days,
      end_date: Date.current
    }
    assert_response :success
  end

  test "should get index with account filter" do
    get transactions_url, params: { account_id: @bank_account.id }
    assert_response :success
  end

  test "should get new" do
    get new_transaction_url
    assert_response :success
    assert_select "h1", /New Transaction/
    # Should have entry form fields
    assert_select "input[name*='entries_attributes']"
  end

  test "should create transaction" do
    assert_difference("Txn.count") do
      assert_difference("TransactionEntry.count", 2) do
        post transactions_url, params: {
          txn: {
            date: Date.current,
            description: "New expense transaction",
            notes: "Test notes",
            entries_attributes: {
              "0" => {
                account_id: @expense_type.id == @groceries_account.account_type_id ? @groceries_account.id : @bank_account.id,
                amount: "50.00",
                entry_type: "debit"
              },
              "1" => {
                account_id: @bank_account.id,
                amount: "50.00",
                entry_type: "credit"
              }
            }
          }
        }
      end
    end

    assert_redirected_to transaction_url(Txn.last)
    follow_redirect!
    assert_select "h1", /New expense transaction/
  end

  test "should not create unbalanced transaction" do
    assert_no_difference("Txn.count") do
      post transactions_url, params: {
        txn: {
          date: Date.current,
          description: "Unbalanced transaction",
          entries_attributes: {
            "0" => {
              account_id: @groceries_account.id,
              amount: "100.00",
              entry_type: "debit"
            },
            "1" => {
              account_id: @bank_account.id,
              amount: "50.00",
              entry_type: "credit"
            }
          }
        }
      }
    end
    assert_response :unprocessable_entity
  end

  test "should show transaction" do
    get transaction_url(@transaction)
    assert_response :success
    assert_select "h1", @transaction.description
    # Should display entries
    assert_select "table tbody tr", 2
  end

  test "should get edit" do
    get edit_transaction_url(@transaction)
    assert_response :success
    assert_select "h1", /Edit Transaction/
    # Should show read-only entries
    assert_select "span", /Read-only/
  end

  test "should update transaction metadata" do
    patch transaction_url(@transaction), params: {
      txn: {
        description: "Updated description",
        notes: "Updated notes",
        date: Date.current - 1.day
      }
    }
    assert_redirected_to transaction_url(@transaction)
    @transaction.reload
    assert_equal "Updated description", @transaction.description
    assert_equal "Updated notes", @transaction.notes
  end

  test "should destroy transaction" do
    assert_difference("Txn.count", -1) do
      assert_difference("TransactionEntry.count", -2) do
        delete transaction_url(@transaction)
      end
    end
    assert_redirected_to transactions_url
  end

  test "should redirect to index when transaction not found" do
    get transaction_url(id: 999999)
    assert_redirected_to transactions_url
  end

  test "index should show transaction in list" do
    get transactions_url
    assert_response :success
    assert_select "td", /#{@transaction.date.strftime('%b %d, %Y')}/
    assert_select "a", @transaction.description
  end

  test "show should display balance status" do
    get transaction_url(@transaction)
    assert_response :success
    assert_select "span", /balanced/i
  end
end
