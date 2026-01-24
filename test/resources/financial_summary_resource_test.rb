# frozen_string_literal: true

require "test_helper"

class FinancialSummaryResourceTest < ActiveSupport::TestCase
  setup do
    @resource = FinancialSummaryResource.new
  end

  # ===========================================
  # Resource metadata tests
  # ===========================================

  test "resource_name is financial_summary" do
    assert_equal "financial_summary", FinancialSummaryResource.resource_name
  end

  test "uri is financial://summary" do
    assert_equal "financial://summary", FinancialSummaryResource.uri
  end

  test "description is present" do
    assert_equal "Quick financial overview including total assets, liabilities, net worth, and recent activity",
                 FinancialSummaryResource.description
  end

  test "mime_type is application/json" do
    assert_equal "application/json", FinancialSummaryResource.mime_type
  end

  # ===========================================
  # Content tests
  # ===========================================

  test "content returns valid JSON" do
    content = @resource.content
    parsed = JSON.parse(content)

    assert_kind_of Hash, parsed
  end

  test "content returns summary with correct structure" do
    content = @resource.content
    parsed = JSON.parse(content)

    assert parsed.key?("total_assets")
    assert parsed.key?("total_liabilities")
    assert parsed.key?("net_worth")
    assert parsed.key?("formatted_total_assets")
    assert parsed.key?("formatted_total_liabilities")
    assert parsed.key?("formatted_net_worth")
    assert parsed.key?("recent_activity")
    assert parsed.key?("generated_at")
  end

  test "total_assets is calculated correctly" do
    content = @resource.content
    parsed = JSON.parse(content)

    # HDFC: 10000000 - 150000 = 9850000 paise
    # Cash: 0 - 35000 = -35000 paise
    # Total assets from fixtures
    expected_assets = Account.active.assets.sum(&:balance)
    assert_equal expected_assets, parsed["total_assets"]
  end

  test "total_liabilities is calculated correctly" do
    content = @resource.content
    parsed = JSON.parse(content)

    expected_liabilities = Account.active.liabilities.sum(&:balance)
    assert_equal expected_liabilities, parsed["total_liabilities"]
  end

  test "net_worth is assets minus liabilities" do
    content = @resource.content
    parsed = JSON.parse(content)

    expected_net_worth = parsed["total_assets"] - parsed["total_liabilities"]
    assert_equal expected_net_worth, parsed["net_worth"]
  end

  test "formatted amounts are in INR format" do
    content = @resource.content
    parsed = JSON.parse(content)

    assert parsed["formatted_total_assets"].start_with?("INR ")
    assert parsed["formatted_total_liabilities"].start_with?("INR ")
    assert parsed["formatted_net_worth"].start_with?("INR ")
  end

  # ===========================================
  # Recent activity tests
  # ===========================================

  test "recent_activity contains expected fields" do
    content = @resource.content
    parsed = JSON.parse(content)

    activity = parsed["recent_activity"]
    assert activity.key?("period_days")
    assert activity.key?("start_date")
    assert activity.key?("end_date")
    assert activity.key?("transaction_count")
    assert activity.key?("total_income")
    assert activity.key?("total_expenses")
    assert activity.key?("formatted_total_income")
    assert activity.key?("formatted_total_expenses")
  end

  test "recent_activity period is 30 days" do
    content = @resource.content
    parsed = JSON.parse(content)

    activity = parsed["recent_activity"]
    assert_equal 30, activity["period_days"]
  end

  test "recent_activity end_date is today" do
    content = @resource.content
    parsed = JSON.parse(content)

    activity = parsed["recent_activity"]
    assert_equal Date.current.to_s, activity["end_date"]
  end

  test "recent_activity start_date is 30 days ago" do
    content = @resource.content
    parsed = JSON.parse(content)

    activity = parsed["recent_activity"]
    expected_start = 30.days.ago.to_date.to_s
    assert_equal expected_start, activity["start_date"]
  end

  test "recent_activity transaction_count is correct" do
    content = @resource.content
    parsed = JSON.parse(content)

    activity = parsed["recent_activity"]
    start_date = 30.days.ago.to_date
    end_date = Date.current
    expected_count = Txn.by_date_range(start_date, end_date).count

    assert_equal expected_count, activity["transaction_count"]
  end

  test "recent_activity total_income is non-negative" do
    content = @resource.content
    parsed = JSON.parse(content)

    activity = parsed["recent_activity"]
    assert activity["total_income"] >= 0
  end

  test "recent_activity total_expenses is non-negative" do
    content = @resource.content
    parsed = JSON.parse(content)

    activity = parsed["recent_activity"]
    assert activity["total_expenses"] >= 0
  end

  test "generated_at is a valid ISO8601 timestamp" do
    content = @resource.content
    parsed = JSON.parse(content)

    # Should not raise an error
    time = Time.iso8601(parsed["generated_at"])
    assert_kind_of Time, time
  end
end
