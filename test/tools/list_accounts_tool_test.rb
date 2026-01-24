# frozen_string_literal: true

require "test_helper"

class ListAccountsToolTest < ActiveSupport::TestCase
  setup do
    @tool = ListAccountsTool.new
  end

  # ===========================================
  # Basic functionality tests
  # ===========================================

  test "tool_name is list_accounts" do
    assert_equal "list_accounts", ListAccountsTool.tool_name
  end

  test "call returns all accounts when no filters provided" do
    result = @tool.call

    assert result[:success]
    assert_kind_of Array, result[:accounts]
    assert result[:accounts].size >= 8
    assert result[:count] >= 8
  end

  test "call returns accounts with correct structure" do
    result = @tool.call

    assert result[:success]
    account = result[:accounts].first
    assert account.key?(:id)
    assert account.key?(:name)
    assert account.key?(:description)
    assert account.key?(:type)
    assert account.key?(:currency)
    assert account.key?(:is_active)
    assert account.key?(:balance)
    assert account.key?(:formatted_balance)
  end

  # ===========================================
  # Filter by active status tests
  # ===========================================

  test "call filters by active status true" do
    result = @tool.call(active: true)

    assert result[:success]
    result[:accounts].each do |account|
      assert account[:is_active]
    end
  end

  test "call filters by active status false" do
    result = @tool.call(active: false)

    assert result[:success]
    result[:accounts].each do |account|
      assert_not account[:is_active]
    end
    account_names = result[:accounts].map { |a| a[:name] }
    assert_includes account_names, "Old Savings"
  end

  # ===========================================
  # Filter by type tests
  # ===========================================

  test "call filters by type name Asset" do
    result = @tool.call(type: "Asset")

    assert result[:success]
    result[:accounts].each do |account|
      assert_equal "Asset", account[:type]
    end
  end

  test "call filters by type name lowercase" do
    result = @tool.call(type: "expense")

    assert result[:success]
    result[:accounts].each do |account|
      assert_equal "Expense", account[:type]
    end
  end

  test "call filters by type ID" do
    asset_type = account_types(:asset)
    result = @tool.call(type: asset_type.id.to_s)

    assert result[:success]
    result[:accounts].each do |account|
      assert_equal "Asset", account[:type]
    end
  end

  test "call returns error for invalid type" do
    result = @tool.call(type: "InvalidType")

    assert_not result[:success]
    assert_equal "Invalid account type", result[:error]
  end

  # ===========================================
  # Combined filters tests
  # ===========================================

  test "call combines type and active filters" do
    result = @tool.call(type: "Asset", active: true)

    assert result[:success]
    result[:accounts].each do |account|
      assert_equal "Asset", account[:type]
      assert account[:is_active]
    end
  end
end
