# frozen_string_literal: true

require "test_helper"

class RecordExpensePromptTest < ActiveSupport::TestCase
  def setup
    @prompt = RecordExpensePrompt.new
  end

  # ============================================
  # Metadata tests
  # ============================================

  test "has correct prompt name" do
    assert_equal "record_expense", RecordExpensePrompt.prompt_name
  end

  test "has description" do
    assert_not_nil RecordExpensePrompt.description
    assert_match(/expense/i, RecordExpensePrompt.description)
  end

  test "has required arguments" do
    args = RecordExpensePrompt.argument_definitions

    amount_arg = args.find { |a| a[:name] == "amount" }
    assert_not_nil amount_arg
    assert amount_arg[:required]
    assert_equal "number", amount_arg[:type]

    vendor_arg = args.find { |a| a[:name] == "vendor" }
    assert_not_nil vendor_arg
    assert vendor_arg[:required]
    assert_equal "string", vendor_arg[:type]
  end

  test "has optional category argument" do
    args = RecordExpensePrompt.argument_definitions

    category_arg = args.find { |a| a[:name] == "category" }
    assert_not_nil category_arg
    assert_not category_arg[:required]
    assert_equal "string", category_arg[:type]
  end

  # ============================================
  # Render tests
  # ============================================

  test "render includes amount and vendor" do
    result = @prompt.render(amount: 500, vendor: "Big Bazaar")

    assert_match(/500/, result)
    assert_match(/Big Bazaar/, result)
    assert_match(/50000/, result) # 500 rupees = 50000 paise
  end

  test "render includes category when provided" do
    result = @prompt.render(amount: 100, vendor: "Store", category: "Groceries")

    assert_match(/Groceries/, result)
  end

  test "render explains double-entry bookkeeping" do
    result = @prompt.render(amount: 200, vendor: "Restaurant")

    assert_match(/double-entry/i, result)
    assert_match(/debit/i, result)
    assert_match(/credit/i, result)
  end

  test "render mentions create_transaction tool" do
    result = @prompt.render(amount: 150, vendor: "Shop")

    assert_match(/create_transaction/, result)
  end

  test "render mentions list_accounts tool" do
    result = @prompt.render(amount: 150, vendor: "Shop")

    assert_match(/list_accounts/, result)
  end

  test "render includes today's date" do
    result = @prompt.render(amount: 100, vendor: "Test")

    assert_match(/#{Date.today}/, result)
  end

  # ============================================
  # Call tests (MCP response format)
  # ============================================

  test "call returns MCP-formatted response" do
    result = RecordExpensePrompt.call(amount: 500, vendor: "Test Store")

    assert_kind_of Hash, result
    assert_includes result.keys, :messages
    assert_equal "user", result[:messages][0][:role]
    assert_equal "text", result[:messages][0][:content][:type]
  end

  test "call includes rendered prompt in message" do
    result = RecordExpensePrompt.call(amount: 750, vendor: "Amazon")

    text = result[:messages][0][:content][:text]
    assert_match(/750/, text)
    assert_match(/Amazon/, text)
  end
end
