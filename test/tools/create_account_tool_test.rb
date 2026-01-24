# frozen_string_literal: true

require "test_helper"

class CreateAccountToolTest < ActiveSupport::TestCase
  setup do
    @tool = CreateAccountTool.new
  end

  # ===========================================
  # Basic functionality tests
  # ===========================================

  test "tool_name is create_account" do
    assert_equal "create_account", CreateAccountTool.tool_name
  end

  test "call creates account with required params" do
    asset_type = account_types(:asset)

    result = @tool.call(
      name: "New Test Account",
      account_type_id: asset_type.id
    )

    assert result[:success]
    assert_equal "New Test Account", result[:account][:name]
    assert_equal "Asset", result[:account][:type]
    assert_equal "INR", result[:account][:currency]
    assert result[:account][:is_active]
  end

  test "call creates account with all params" do
    liability_type = account_types(:liability)

    result = @tool.call(
      name: "Credit Card Account",
      account_type_id: liability_type.id,
      description: "My credit card",
      currency: "USD"
    )

    assert result[:success]
    assert_equal "Credit Card Account", result[:account][:name]
    assert_equal "My credit card", result[:account][:description]
    assert_equal "Liability", result[:account][:type]
    assert_equal "USD", result[:account][:currency]
  end

  test "call uses default currency INR" do
    asset_type = account_types(:asset)

    result = @tool.call(
      name: "Default Currency Account",
      account_type_id: asset_type.id
    )

    assert result[:success]
    assert_equal "INR", result[:account][:currency]
  end

  # ===========================================
  # Error handling tests
  # ===========================================

  test "call returns error for non-existent account type" do
    result = @tool.call(
      name: "Test Account",
      account_type_id: 99999
    )

    assert_not result[:success]
    assert_includes result[:errors], "Account type not found"
  end

  test "call returns error for blank name" do
    asset_type = account_types(:asset)

    result = @tool.call(
      name: "",
      account_type_id: asset_type.id
    )

    assert_not result[:success]
    assert result[:errors].any? { |e| e.include?("Name") }
  end

  # ===========================================
  # Account structure tests
  # ===========================================

  test "call returns account with correct structure" do
    income_type = account_types(:income)

    result = @tool.call(
      name: "Freelance Income",
      account_type_id: income_type.id,
      description: "Side income"
    )

    assert result[:success]
    assert result[:account].key?(:id)
    assert result[:account].key?(:name)
    assert result[:account].key?(:description)
    assert result[:account].key?(:type)
    assert result[:account].key?(:currency)
    assert result[:account].key?(:is_active)
    assert result[:account].key?(:balance)
    assert result[:account].key?(:formatted_balance)
  end

  test "call creates account with zero balance" do
    expense_type = account_types(:expense)

    result = @tool.call(
      name: "New Expense Category",
      account_type_id: expense_type.id
    )

    assert result[:success]
    assert_equal 0, result[:account][:balance]
    assert_equal "INR 0.00", result[:account][:formatted_balance]
  end
end
