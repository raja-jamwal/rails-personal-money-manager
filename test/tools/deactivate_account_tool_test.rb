# frozen_string_literal: true

require "test_helper"

class DeactivateAccountToolTest < ActiveSupport::TestCase
  setup do
    @tool = DeactivateAccountTool.new
  end

  # ===========================================
  # Basic functionality tests
  # ===========================================

  test "tool_name is deactivate_account" do
    assert_equal "deactivate_account", DeactivateAccountTool.tool_name
  end

  test "call deactivates active account" do
    account = accounts(:dining)
    assert account.is_active

    result = @tool.call(id: account.id)

    assert result[:success]
    assert_not result[:account][:is_active]
    assert_equal "Account successfully deactivated", result[:message]
    account.reload
    assert_not account.is_active
  end

  test "call returns deactivated account with correct structure" do
    account = accounts(:cash)

    result = @tool.call(id: account.id)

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

  # ===========================================
  # Error handling tests
  # ===========================================

  test "call returns error for non-existent account" do
    result = @tool.call(id: 99999)

    assert_not result[:success]
    assert_equal "Account not found", result[:error]
  end

  test "call returns error for already inactive account" do
    account = accounts(:inactive_account)
    assert_not account.is_active

    result = @tool.call(id: account.id)

    assert_not result[:success]
    assert_equal "Account is already inactive", result[:error]
  end

  # ===========================================
  # State verification tests
  # ===========================================

  test "call preserves other account attributes" do
    account = accounts(:hdfc_bank)
    original_name = account.name
    original_description = account.description
    original_currency = account.currency

    result = @tool.call(id: account.id)

    assert result[:success]
    assert_equal original_name, result[:account][:name]
    assert_equal original_description, result[:account][:description]
    assert_equal original_currency, result[:account][:currency]
  end
end
