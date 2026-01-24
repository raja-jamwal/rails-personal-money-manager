# frozen_string_literal: true

require "test_helper"

class AnalyzeSpendingPromptTest < ActiveSupport::TestCase
  def setup
    @prompt = AnalyzeSpendingPrompt.new
  end

  # ============================================
  # Metadata tests
  # ============================================

  test "has correct prompt name" do
    assert_equal "analyze_spending", AnalyzeSpendingPrompt.prompt_name
  end

  test "has description" do
    assert_not_nil AnalyzeSpendingPrompt.description
    assert_match(/spending/i, AnalyzeSpendingPrompt.description)
  end

  test "has optional period argument" do
    args = AnalyzeSpendingPrompt.argument_definitions

    period_arg = args.find { |a| a[:name] == "period" }
    assert_not_nil period_arg
    assert_not period_arg[:required]
    assert_equal "string", period_arg[:type]
  end

  # ============================================
  # Render tests
  # ============================================

  test "render works without period argument" do
    result = @prompt.render

    assert_not_nil result
    assert_match(/income_statement/, result)
    assert_match(/account_summary/, result)
  end

  test "render works with period argument" do
    result = @prompt.render(period: "this month")

    assert_not_nil result
    assert_match(/this month/i, result)
  end

  test "render mentions income_statement tool" do
    result = @prompt.render

    assert_match(/income_statement/, result)
    assert_match(/start_date/, result)
    assert_match(/end_date/, result)
  end

  test "render mentions account_summary tool" do
    result = @prompt.render

    assert_match(/account_summary/, result)
    assert_match(/account_id/, result)
  end

  test "render mentions list_accounts tool" do
    result = @prompt.render

    assert_match(/list_accounts/, result)
  end

  test "render mentions list_transactions tool" do
    result = @prompt.render

    assert_match(/list_transactions/, result)
  end

  test "render includes suggested date ranges" do
    result = @prompt.render

    assert_match(/This Month/, result)
    assert_match(/Last Month/, result)
    assert_match(/Last 30 Days/, result)
  end

  test "render includes analysis tips" do
    result = @prompt.render

    assert_match(/analysis/i, result)
    assert_match(/pattern/i, result)
  end

  # ============================================
  # Period parsing tests
  # ============================================

  test "render calculates dates for this month" do
    result = @prompt.render(period: "this month")

    assert_match(/#{Date.today.beginning_of_month}/, result)
    assert_match(/#{Date.today}/, result)
  end

  test "render calculates dates for last month" do
    result = @prompt.render(period: "last month")

    expected_start = (Date.today - 1.month).beginning_of_month
    assert_match(/#{expected_start}/, result)
  end

  test "render calculates dates for last N days" do
    result = @prompt.render(period: "last 30 days")

    expected_start = Date.today - 30
    assert_match(/#{expected_start}/, result)
  end

  test "render calculates dates for this quarter" do
    result = @prompt.render(period: "this quarter")

    expected_start = Date.today.beginning_of_quarter
    assert_match(/#{expected_start}/, result)
  end

  test "render calculates dates for this year" do
    result = @prompt.render(period: "this year")

    expected_start = Date.today.beginning_of_year
    assert_match(/#{expected_start}/, result)
  end

  test "render calculates dates for YYYY-MM format" do
    result = @prompt.render(period: "2024-06")

    assert_match(/2024-06-01/, result)
  end

  # ============================================
  # Call tests (MCP response format)
  # ============================================

  test "call returns MCP-formatted response" do
    result = AnalyzeSpendingPrompt.call

    assert_kind_of Hash, result
    assert_includes result.keys, :messages
    assert_equal "user", result[:messages][0][:role]
  end

  test "call works with period argument" do
    result = AnalyzeSpendingPrompt.call(period: "last 7 days")

    text = result[:messages][0][:content][:text]
    assert_match(/income_statement/, text)
  end
end
