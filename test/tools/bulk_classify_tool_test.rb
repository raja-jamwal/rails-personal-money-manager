# frozen_string_literal: true

require "test_helper"

class BulkClassifyToolTest < ActiveSupport::TestCase
  test "tool has correct name" do
    assert_equal "bulk_classify", BulkClassifyTool.tool_name
  end

  test "tool has description" do
    assert_includes BulkClassifyTool.description, "multiple transactions"
  end

  test "returns error when Claude Code CLI is not available" do
    original_method = ClassificationService.method(:claude_code_available?)
    ClassificationService.define_singleton_method(:claude_code_available?) { false }

    begin
      tool = BulkClassifyTool.new
      result = tool.call(transactions: [
        { description: "Test", amount: 10000 }
      ])

      assert_not result[:success]
      assert_includes result[:error], "Claude Code CLI is not available"
    ensure
      ClassificationService.define_singleton_method(:claude_code_available?, original_method)
    end
  end

  test "validates transactions have description" do
    tool = BulkClassifyTool.new
    result = tool.call(transactions: [
      { amount: 10000 }
    ])

    assert_not result[:success]
    assert_includes result[:error], "missing description"
  end

  test "validates transactions have valid amount" do
    tool = BulkClassifyTool.new
    result = tool.call(transactions: [
      { description: "Test", amount: "invalid" }
    ])

    assert_not result[:success]
    assert_includes result[:error], "invalid amount"
  end

  test "processes multiple transactions" do
    mock_results = [
      {
        success: true,
        suggestions: [{ expense_account: "Dining Out", confidence: 0.9 }],
        payment_account_suggestion: "Cash",
        is_income: false,
        original: { description: "SWIGGY", amount: 45000 }
      },
      {
        success: true,
        suggestions: [{ expense_account: "Shopping", confidence: 0.85 }],
        payment_account_suggestion: "Cash",
        is_income: false,
        original: { description: "AMAZON", amount: 150000 }
      }
    ]

    original_available = ClassificationService.method(:claude_code_available?)
    original_bulk = ClassificationService.method(:bulk_classify)

    ClassificationService.define_singleton_method(:claude_code_available?) { true }
    ClassificationService.define_singleton_method(:bulk_classify) { |_transactions| mock_results }

    begin
      tool = BulkClassifyTool.new
      result = tool.call(transactions: [
        { description: "SWIGGY", amount: 45000 },
        { description: "AMAZON", amount: 150000 }
      ])

      assert result[:success]
      assert_equal 2, result[:classifications].length
    ensure
      ClassificationService.define_singleton_method(:claude_code_available?, original_available)
      ClassificationService.define_singleton_method(:bulk_classify, original_bulk)
    end
  end

  test "handles string keys in transactions" do
    mock_results = [{
      success: true,
      suggestions: [],
      payment_account_suggestion: nil,
      is_income: false,
      original: { description: "Test", amount: 10000, merchant: nil }
    }]

    original_available = ClassificationService.method(:claude_code_available?)
    original_bulk = ClassificationService.method(:bulk_classify)

    ClassificationService.define_singleton_method(:claude_code_available?) { true }
    ClassificationService.define_singleton_method(:bulk_classify) { |_transactions| mock_results }

    begin
      tool = BulkClassifyTool.new
      result = tool.call(transactions: [
        { "description" => "Test", "amount" => 10000 }
      ])

      assert result[:success]
    ensure
      ClassificationService.define_singleton_method(:claude_code_available?, original_available)
      ClassificationService.define_singleton_method(:bulk_classify, original_bulk)
    end
  end

  test "includes merchant in classification" do
    captured_transactions = nil

    original_available = ClassificationService.method(:claude_code_available?)
    original_bulk = ClassificationService.method(:bulk_classify)

    ClassificationService.define_singleton_method(:claude_code_available?) { true }
    ClassificationService.define_singleton_method(:bulk_classify) do |transactions|
      captured_transactions = transactions
      transactions.map do |t|
        {
          success: true,
          suggestions: [],
          payment_account_suggestion: nil,
          is_income: false,
          original: t
        }
      end
    end

    begin
      tool = BulkClassifyTool.new
      tool.call(transactions: [
        { description: "ORDER 123", amount: 45000, merchant: "Swiggy" }
      ])

      assert_equal "Swiggy", captured_transactions.first[:merchant]
    ensure
      ClassificationService.define_singleton_method(:claude_code_available?, original_available)
      ClassificationService.define_singleton_method(:bulk_classify, original_bulk)
    end
  end
end
