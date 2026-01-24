# frozen_string_literal: true

require "test_helper"

class TransferFundsPromptTest < ActiveSupport::TestCase
  def setup
    @prompt = TransferFundsPrompt.new
  end

  # ============================================
  # Metadata tests
  # ============================================

  test "has correct prompt name" do
    assert_equal "transfer_funds", TransferFundsPrompt.prompt_name
  end

  test "has description" do
    assert_not_nil TransferFundsPrompt.description
    assert_match(/transfer/i, TransferFundsPrompt.description)
  end

  test "has required arguments" do
    args = TransferFundsPrompt.argument_definitions

    amount_arg = args.find { |a| a[:name] == "amount" }
    assert_not_nil amount_arg
    assert amount_arg[:required]
    assert_equal "number", amount_arg[:type]

    from_arg = args.find { |a| a[:name] == "from_account" }
    assert_not_nil from_arg
    assert from_arg[:required]
    assert_equal "string", from_arg[:type]

    to_arg = args.find { |a| a[:name] == "to_account" }
    assert_not_nil to_arg
    assert to_arg[:required]
    assert_equal "string", to_arg[:type]
  end

  # ============================================
  # Render tests
  # ============================================

  test "render includes amount and accounts" do
    result = @prompt.render(amount: 5000, from_account: "HDFC Bank", to_account: "Cash")

    assert_match(/5000/, result)
    assert_match(/HDFC Bank/, result)
    assert_match(/Cash/, result)
    assert_match(/500000/, result) # 5000 rupees = 500000 paise
  end

  test "render explains double-entry bookkeeping for transfers" do
    result = @prompt.render(amount: 1000, from_account: "Bank", to_account: "Cash")

    assert_match(/double-entry/i, result)
    assert_match(/debit/i, result)
    assert_match(/credit/i, result)
  end

  test "render explains that transfers dont affect income or expenses" do
    result = @prompt.render(amount: 2000, from_account: "Savings", to_account: "Checking")

    assert_match(/doesn.*t.*involve.*income.*expense/i, result)
  end

  test "render mentions create_transaction tool" do
    result = @prompt.render(amount: 500, from_account: "A", to_account: "B")

    assert_match(/create_transaction/, result)
  end

  test "render explains ATM withdrawal scenario" do
    result = @prompt.render(amount: 2000, from_account: "Bank", to_account: "Cash")

    assert_match(/ATM/i, result)
  end

  test "render explains credit card payment scenario" do
    result = @prompt.render(amount: 10000, from_account: "Bank", to_account: "Credit Card")

    assert_match(/credit card.*payment/i, result)
    assert_match(/liability/i, result)
  end

  test "render mentions get_account_balance for verification" do
    result = @prompt.render(amount: 500, from_account: "A", to_account: "B")

    assert_match(/get_account_balance/, result)
    assert_match(/verif/i, result)
  end

  # ============================================
  # Call tests (MCP response format)
  # ============================================

  test "call returns MCP-formatted response" do
    result = TransferFundsPrompt.call(amount: 3000, from_account: "HDFC", to_account: "Cash")

    assert_kind_of Hash, result
    assert_includes result.keys, :messages
    assert_equal "user", result[:messages][0][:role]
  end

  test "call includes rendered prompt in message" do
    result = TransferFundsPrompt.call(amount: 7500, from_account: "Savings", to_account: "Cash")

    text = result[:messages][0][:content][:text]
    assert_match(/7500/, text)
    assert_match(/Savings/, text)
    assert_match(/Cash/, text)
  end
end
