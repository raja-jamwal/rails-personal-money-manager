# frozen_string_literal: true

require "test_helper"

class RecordIncomePromptTest < ActiveSupport::TestCase
  def setup
    @prompt = RecordIncomePrompt.new
  end

  # ============================================
  # Metadata tests
  # ============================================

  test "has correct prompt name" do
    assert_equal "record_income", RecordIncomePrompt.prompt_name
  end

  test "has description" do
    assert_not_nil RecordIncomePrompt.description
    assert_match(/income/i, RecordIncomePrompt.description)
  end

  test "has required arguments" do
    args = RecordIncomePrompt.argument_definitions

    amount_arg = args.find { |a| a[:name] == "amount" }
    assert_not_nil amount_arg
    assert amount_arg[:required]
    assert_equal "number", amount_arg[:type]

    source_arg = args.find { |a| a[:name] == "source" }
    assert_not_nil source_arg
    assert source_arg[:required]
    assert_equal "string", source_arg[:type]

    deposit_arg = args.find { |a| a[:name] == "deposit_account" }
    assert_not_nil deposit_arg
    assert deposit_arg[:required]
    assert_equal "string", deposit_arg[:type]
  end

  # ============================================
  # Render tests
  # ============================================

  test "render includes amount and source" do
    result = @prompt.render(amount: 50000, source: "Salary", deposit_account: "HDFC Bank")

    assert_match(/50000/, result)
    assert_match(/Salary/, result)
    assert_match(/5000000/, result) # 50000 rupees = 5000000 paise
  end

  test "render includes deposit account" do
    result = @prompt.render(amount: 1000, source: "Freelance", deposit_account: "SBI Account")

    assert_match(/SBI Account/, result)
  end

  test "render explains double-entry bookkeeping for income" do
    result = @prompt.render(amount: 10000, source: "Consulting", deposit_account: "Bank")

    assert_match(/double-entry/i, result)
    assert_match(/debit/i, result)
    assert_match(/credit/i, result)
  end

  test "render explains that income accounts have credit normal balance" do
    result = @prompt.render(amount: 5000, source: "Interest", deposit_account: "Savings")

    assert_match(/credit.*normal balance/i, result)
  end

  test "render mentions create_transaction tool" do
    result = @prompt.render(amount: 2000, source: "Income", deposit_account: "Account")

    assert_match(/create_transaction/, result)
  end

  test "render mentions list_accounts tool for Income type" do
    result = @prompt.render(amount: 2000, source: "Income", deposit_account: "Account")

    assert_match(/list_accounts.*type.*Income/m, result)
  end

  test "render mentions reference_number option" do
    result = @prompt.render(amount: 30000, source: "Salary", deposit_account: "Bank")

    assert_match(/reference_number/, result)
  end

  # ============================================
  # Call tests (MCP response format)
  # ============================================

  test "call returns MCP-formatted response" do
    result = RecordIncomePrompt.call(amount: 25000, source: "Salary", deposit_account: "HDFC")

    assert_kind_of Hash, result
    assert_includes result.keys, :messages
    assert_equal "user", result[:messages][0][:role]
  end

  test "call includes rendered prompt in message" do
    result = RecordIncomePrompt.call(amount: 15000, source: "Freelance", deposit_account: "ICICI")

    text = result[:messages][0][:content][:text]
    assert_match(/15000/, text)
    assert_match(/Freelance/, text)
    assert_match(/ICICI/, text)
  end
end
