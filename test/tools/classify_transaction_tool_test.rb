# frozen_string_literal: true

require "test_helper"

class ClassifyTransactionToolTest < ActiveSupport::TestCase
  test "tool has correct name" do
    assert_equal "classify_transaction", ClassifyTransactionTool.tool_name
  end

  test "tool has description" do
    assert_includes ClassifyTransactionTool.description, "Classify a transaction"
  end

  test "returns error when Claude Code CLI is not available" do
    original_method = ClassificationService.method(:claude_code_available?)
    ClassificationService.define_singleton_method(:claude_code_available?) { false }

    begin
      tool = ClassifyTransactionTool.new
      result = tool.call(description: "SWIGGY ORDER", amount: 45000)

      assert_not result[:success]
      assert_includes result[:error], "Claude Code CLI is not available"
      assert_equal "Visit https://claude.ai/code to install Claude Code CLI", result[:install_instructions]
    ensure
      ClassificationService.define_singleton_method(:claude_code_available?, original_method)
    end
  end

  test "includes formatted amount in successful response" do
    mock_result = {
      success: true,
      suggestions: [{ expense_account: "Dining Out", confidence: 0.9, reasoning: "Food delivery" }],
      payment_account_suggestion: "Cash",
      is_income: false
    }

    original_method = ClassificationService.method(:classify)
    ClassificationService.define_singleton_method(:classify) { |**_args| mock_result }

    begin
      tool = ClassifyTransactionTool.new
      result = tool.call(description: "SWIGGY ORDER", amount: 45000)

      assert result[:success]
      assert_equal "INR 450.00", result[:formatted_amount]
      assert_equal "SWIGGY ORDER", result[:original_description]
      assert_equal 45000, result[:original_amount]
    ensure
      ClassificationService.define_singleton_method(:classify, original_method)
    end
  end

  test "passes merchant to classification service" do
    call_args = nil
    mock_classify = lambda do |description:, amount:, merchant:|
      call_args = { description: description, amount: amount, merchant: merchant }
      { success: true, suggestions: [], payment_account_suggestion: nil, is_income: false }
    end

    original_method = ClassificationService.method(:classify)
    ClassificationService.define_singleton_method(:classify, &mock_classify)

    begin
      tool = ClassifyTransactionTool.new
      tool.call(description: "Test", amount: 10000, merchant: "Amazon")

      assert_equal "Amazon", call_args[:merchant]
    ensure
      ClassificationService.define_singleton_method(:classify, original_method)
    end
  end

  test "handles nil merchant" do
    mock_result = {
      success: true,
      suggestions: [],
      payment_account_suggestion: nil,
      is_income: false
    }

    original_method = ClassificationService.method(:classify)
    ClassificationService.define_singleton_method(:classify) { |**_args| mock_result }

    begin
      tool = ClassifyTransactionTool.new
      result = tool.call(description: "Test", amount: 10000)

      assert result[:success]
    ensure
      ClassificationService.define_singleton_method(:classify, original_method)
    end
  end
end
