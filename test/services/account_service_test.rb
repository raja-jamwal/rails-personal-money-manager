# frozen_string_literal: true

require "test_helper"

class AccountServiceTest < ActiveSupport::TestCase
  # ===========================================
  # list_accounts tests
  # ===========================================

  test "list_accounts returns all accounts when no filters provided" do
    result = AccountService.list_accounts

    assert result[:success]
    assert_kind_of ActiveRecord::Relation, result[:accounts]
    assert result[:accounts].count >= 8 # We have 8 fixtures
  end

  test "list_accounts filters by active status true" do
    result = AccountService.list_accounts(active: true)

    assert result[:success]
    result[:accounts].each do |account|
      assert account.is_active
    end
  end

  test "list_accounts filters by active status false" do
    result = AccountService.list_accounts(active: false)

    assert result[:success]
    result[:accounts].each do |account|
      assert_not account.is_active
    end
    assert_includes result[:accounts].map(&:name), "Old Savings"
  end

  test "list_accounts filters by active status with string true" do
    result = AccountService.list_accounts(active: "true")

    assert result[:success]
    result[:accounts].each do |account|
      assert account.is_active
    end
  end

  test "list_accounts filters by type name Asset" do
    result = AccountService.list_accounts(type: "Asset")

    assert result[:success]
    result[:accounts].each do |account|
      assert_equal "Asset", account.account_type.name
    end
  end

  test "list_accounts filters by type name lowercase" do
    result = AccountService.list_accounts(type: "asset")

    assert result[:success]
    result[:accounts].each do |account|
      assert_equal "Asset", account.account_type.name
    end
  end

  test "list_accounts filters by type ID" do
    asset_type = account_types(:asset)
    result = AccountService.list_accounts(type: asset_type.id)

    assert result[:success]
    result[:accounts].each do |account|
      assert_equal asset_type.id, account.account_type_id
    end
  end

  test "list_accounts filters by type ID as string" do
    expense_type = account_types(:expense)
    result = AccountService.list_accounts(type: expense_type.id.to_s)

    assert result[:success]
    result[:accounts].each do |account|
      assert_equal expense_type.id, account.account_type_id
    end
  end

  test "list_accounts returns error for invalid type name" do
    result = AccountService.list_accounts(type: "InvalidType")

    assert_not result[:success]
    assert_equal "Invalid account type", result[:error]
  end

  test "list_accounts returns error for invalid type ID" do
    result = AccountService.list_accounts(type: 99999)

    assert_not result[:success]
    assert_equal "Invalid account type", result[:error]
  end

  test "list_accounts combines type and active filters" do
    result = AccountService.list_accounts(type: "Asset", active: true)

    assert result[:success]
    result[:accounts].each do |account|
      assert_equal "Asset", account.account_type.name
      assert account.is_active
    end
  end

  test "list_accounts returns accounts ordered by name" do
    result = AccountService.list_accounts

    assert result[:success]
    names = result[:accounts].pluck(:name)
    assert_equal names.sort, names
  end

  # ===========================================
  # get_account tests
  # ===========================================

  test "get_account returns account with balance" do
    account = accounts(:hdfc_bank)
    result = AccountService.get_account(account.id)

    assert result[:success]
    assert_equal account, result[:account]
    assert_equal account.balance, result[:balance]
    assert_equal account.formatted_balance, result[:formatted_balance]
  end

  test "get_account returns error for nil id" do
    result = AccountService.get_account(nil)

    assert_not result[:success]
    assert_equal "Account ID is required", result[:error]
  end

  test "get_account returns error for blank id" do
    result = AccountService.get_account("")

    assert_not result[:success]
    assert_equal "Account ID is required", result[:error]
  end

  test "get_account returns error for non-existent account" do
    result = AccountService.get_account(99999)

    assert_not result[:success]
    assert_equal "Account not found", result[:error]
  end

  test "get_account includes account type association" do
    account = accounts(:salary)
    result = AccountService.get_account(account.id)

    assert result[:success]
    assert result[:account].association(:account_type).loaded?
  end

  # ===========================================
  # create_account tests
  # ===========================================

  test "create_account creates account with valid params" do
    params = {
      name: "New Test Account",
      description: "A test account",
      account_type_id: account_types(:asset).id,
      currency: "USD"
    }

    result = AccountService.create_account(params)

    assert result[:success]
    assert_equal "New Test Account", result[:account].name
    assert_equal "A test account", result[:account].description
    assert_equal "USD", result[:account].currency
    assert result[:account].is_active
  end

  test "create_account uses default currency when not provided" do
    params = {
      name: "Default Currency Account",
      account_type_id: account_types(:asset).id
    }

    result = AccountService.create_account(params)

    assert result[:success]
    assert_equal "INR", result[:account].currency
  end

  test "create_account returns error when name is blank" do
    params = {
      name: "",
      account_type_id: account_types(:asset).id
    }

    result = AccountService.create_account(params)

    assert_not result[:success]
    assert_includes result[:errors], "Name is required"
  end

  test "create_account returns error when name is missing" do
    params = {
      account_type_id: account_types(:asset).id
    }

    result = AccountService.create_account(params)

    assert_not result[:success]
    assert_includes result[:errors], "Name is required"
  end

  test "create_account returns error when account_type_id is blank" do
    params = {
      name: "Test Account",
      account_type_id: ""
    }

    result = AccountService.create_account(params)

    assert_not result[:success]
    assert_includes result[:errors], "Account type is required"
  end

  test "create_account returns error when account_type_id is missing" do
    params = {
      name: "Test Account"
    }

    result = AccountService.create_account(params)

    assert_not result[:success]
    assert_includes result[:errors], "Account type is required"
  end

  test "create_account returns error for non-existent account type" do
    params = {
      name: "Test Account",
      account_type_id: 99999
    }

    result = AccountService.create_account(params)

    assert_not result[:success]
    assert_includes result[:errors], "Account type not found"
  end

  test "create_account can set is_active to false" do
    params = {
      name: "Inactive Account",
      account_type_id: account_types(:asset).id,
      is_active: false
    }

    result = AccountService.create_account(params)

    assert result[:success]
    assert_not result[:account].is_active
  end

  # ===========================================
  # update_account tests
  # ===========================================

  test "update_account updates account name" do
    account = accounts(:hdfc_bank)
    result = AccountService.update_account(account.id, { name: "Updated Name" })

    assert result[:success]
    assert_equal "Updated Name", result[:account].name
    account.reload
    assert_equal "Updated Name", account.name
  end

  test "update_account updates multiple fields" do
    account = accounts(:cash)
    params = {
      name: "Updated Cash",
      description: "Updated description",
      currency: "USD"
    }

    result = AccountService.update_account(account.id, params)

    assert result[:success]
    assert_equal "Updated Cash", result[:account].name
    assert_equal "Updated description", result[:account].description
    assert_equal "USD", result[:account].currency
  end

  test "update_account can change account type" do
    account = accounts(:cash)
    expense_type = account_types(:expense)

    result = AccountService.update_account(account.id, { account_type_id: expense_type.id })

    assert result[:success]
    assert_equal expense_type.id, result[:account].account_type_id
  end

  test "update_account returns error for nil id" do
    result = AccountService.update_account(nil, { name: "Test" })

    assert_not result[:success]
    assert_includes result[:errors], "Account ID is required"
  end

  test "update_account returns error for blank id" do
    result = AccountService.update_account("", { name: "Test" })

    assert_not result[:success]
    assert_includes result[:errors], "Account ID is required"
  end

  test "update_account returns error for non-existent account" do
    result = AccountService.update_account(99999, { name: "Test" })

    assert_not result[:success]
    assert_includes result[:errors], "Account not found"
  end

  test "update_account returns error for non-existent account type" do
    account = accounts(:hdfc_bank)
    result = AccountService.update_account(account.id, { account_type_id: 99999 })

    assert_not result[:success]
    assert_includes result[:errors], "Account type not found"
  end

  test "update_account returns validation errors for invalid data" do
    account = accounts(:hdfc_bank)
    result = AccountService.update_account(account.id, { name: "" })

    assert_not result[:success]
    assert result[:errors].any? { |e| e.include?("Name") }
  end

  # ===========================================
  # deactivate_account tests
  # ===========================================

  test "deactivate_account sets is_active to false" do
    account = accounts(:hdfc_bank)
    assert account.is_active

    result = AccountService.deactivate_account(account.id)

    assert result[:success]
    assert_not result[:account].is_active
    account.reload
    assert_not account.is_active
  end

  test "deactivate_account returns error for nil id" do
    result = AccountService.deactivate_account(nil)

    assert_not result[:success]
    assert_equal "Account ID is required", result[:error]
  end

  test "deactivate_account returns error for blank id" do
    result = AccountService.deactivate_account("")

    assert_not result[:success]
    assert_equal "Account ID is required", result[:error]
  end

  test "deactivate_account returns error for non-existent account" do
    result = AccountService.deactivate_account(99999)

    assert_not result[:success]
    assert_equal "Account not found", result[:error]
  end

  test "deactivate_account returns error for already inactive account" do
    account = accounts(:inactive_account)
    assert_not account.is_active

    result = AccountService.deactivate_account(account.id)

    assert_not result[:success]
    assert_equal "Account is already inactive", result[:error]
  end

  # ===========================================
  # get_account_balance tests
  # ===========================================

  test "get_account_balance returns balance details" do
    account = accounts(:hdfc_bank)
    result = AccountService.get_account_balance(account.id)

    assert result[:success]
    assert_equal account.id, result[:account_id]
    assert_equal account.name, result[:account_name]
    assert_equal account.balance, result[:balance]
    assert_equal account.formatted_balance, result[:formatted_balance]
    assert_equal account.currency, result[:currency]
  end

  test "get_account_balance returns zero for account with no entries" do
    account = accounts(:opening_balance_equity)
    result = AccountService.get_account_balance(account.id)

    assert result[:success]
    assert_equal 0, result[:balance]
    assert_equal "INR 0.00", result[:formatted_balance]
  end

  test "get_account_balance returns error for nil id" do
    result = AccountService.get_account_balance(nil)

    assert_not result[:success]
    assert_equal "Account ID is required", result[:error]
  end

  test "get_account_balance returns error for blank id" do
    result = AccountService.get_account_balance("")

    assert_not result[:success]
    assert_equal "Account ID is required", result[:error]
  end

  test "get_account_balance returns error for non-existent account" do
    result = AccountService.get_account_balance(99999)

    assert_not result[:success]
    assert_equal "Account not found", result[:error]
  end

  test "get_account_balance calculates correct balance for asset account" do
    # HDFC bank has: 10000000 debit (salary), 150000 credit (groceries)
    # For asset (debit-normal): balance = debits - credits = 10000000 - 150000 = 9850000
    account = accounts(:hdfc_bank)
    result = AccountService.get_account_balance(account.id)

    assert result[:success]
    assert_equal 9850000, result[:balance]
    assert_equal "INR 98500.00", result[:formatted_balance]
  end
end
