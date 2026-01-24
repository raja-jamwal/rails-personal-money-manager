# frozen_string_literal: true

require "test_helper"

class ClassificationServiceTest < ActiveSupport::TestCase
  test "claude_code_available? returns boolean" do
    result = ClassificationService.claude_code_available?
    assert [true, false].include?(result)
  end

  test "classify returns error when Claude Code CLI is not available" do
    # Override the method for this test
    original_method = ClassificationService.method(:claude_code_available?)
    ClassificationService.define_singleton_method(:claude_code_available?) { false }

    begin
      result = ClassificationService.classify(
        description: "SWIGGY ORDER 12345",
        amount: 45000
      )

      assert_not result[:success]
      assert_includes result[:error], "Claude Code CLI is not available"
      assert_equal "Visit https://claude.ai/code to install Claude Code CLI", result[:install_instructions]
    ensure
      ClassificationService.define_singleton_method(:claude_code_available?, original_method)
    end
  end

  test "bulk_classify returns errors for all transactions when CLI not available" do
    original_method = ClassificationService.method(:claude_code_available?)
    ClassificationService.define_singleton_method(:claude_code_available?) { false }

    begin
      transactions = [
        { description: "SWIGGY ORDER", amount: 45000 },
        { description: "AMAZON PURCHASE", amount: 150000 }
      ]

      results = ClassificationService.bulk_classify(transactions)

      assert_equal 2, results.length
      results.each do |result|
        assert_not result[:success]
        assert_includes result[:error], "Claude Code CLI is not available"
      end
    ensure
      ClassificationService.define_singleton_method(:claude_code_available?, original_method)
    end
  end

  test "parse_classification_response extracts valid JSON" do
    valid_response = <<~JSON
      Here is the classification:
      {
        "suggestions": [
          {
            "expense_account": "Dining Out",
            "confidence": 0.95,
            "reasoning": "Swiggy is a food delivery service"
          }
        ],
        "payment_account_suggestion": "Cash",
        "is_income": false
      }
      That's my suggestion.
    JSON

    result = ClassificationService.send(:parse_classification_response, valid_response)

    assert result[:success]
    assert_equal 1, result[:suggestions].length
    assert_equal "Dining Out", result[:suggestions].first[:expense_account]
    assert_equal "Cash", result[:payment_account_suggestion]
    assert_not result[:is_income]
  end

  test "parse_classification_response handles missing JSON" do
    result = ClassificationService.send(:parse_classification_response, "No JSON here")

    assert_not result[:success]
    assert_includes result[:error], "no JSON found"
  end

  test "parse_classification_response handles invalid JSON" do
    result = ClassificationService.send(:parse_classification_response, "{ invalid json }")

    assert_not result[:success]
    assert_includes result[:error], "Invalid JSON"
  end

  test "build_full_prompt includes description and amount" do
    prompt = ClassificationService.send(:build_full_prompt, "Test Transaction", 50000, nil)

    assert_includes prompt, "Test Transaction"
    assert_includes prompt, "500.00"
    assert_includes prompt, "Transaction Classification Prompt"
  end

  test "build_full_prompt includes merchant when provided" do
    prompt = ClassificationService.send(:build_full_prompt, "Test", 50000, "Amazon")

    assert_includes prompt, "Merchant: Amazon"
  end

  test "build_full_prompt excludes merchant line when nil" do
    prompt = ClassificationService.send(:build_full_prompt, "Test", 50000, nil)

    assert_not_includes prompt, "Merchant:"
  end

  test "load_prompt reads the classification prompt file" do
    prompt = ClassificationService.send(:load_prompt)

    assert_includes prompt, "Transaction Classification Prompt"
    assert_includes prompt, "Available Expense Accounts"
    assert_includes prompt, "Response Format"
  end
end
