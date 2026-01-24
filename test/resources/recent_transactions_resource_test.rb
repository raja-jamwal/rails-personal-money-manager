# frozen_string_literal: true

require "test_helper"

class RecentTransactionsResourceTest < ActiveSupport::TestCase
  setup do
    @resource = RecentTransactionsResource.new
  end

  # ===========================================
  # Resource metadata tests
  # ===========================================

  test "resource_name is recent_transactions" do
    assert_equal "recent_transactions", RecentTransactionsResource.resource_name
  end

  test "uri is transactions://recent" do
    assert_equal "transactions://recent", RecentTransactionsResource.uri
  end

  test "description is present" do
    assert_equal "The 20 most recent transactions with their entries", RecentTransactionsResource.description
  end

  test "mime_type is application/json" do
    assert_equal "application/json", RecentTransactionsResource.mime_type
  end

  # ===========================================
  # Content tests
  # ===========================================

  test "content returns valid JSON" do
    content = @resource.content
    parsed = JSON.parse(content)

    assert_kind_of Array, parsed
  end

  test "content returns transactions with correct structure" do
    content = @resource.content
    parsed = JSON.parse(content)

    txn = parsed.first
    assert txn.key?("id")
    assert txn.key?("date")
    assert txn.key?("description")
    assert txn.key?("amount")
    assert txn.key?("formatted_amount")
    assert txn.key?("entries")
  end

  test "content includes transaction entries" do
    content = @resource.content
    parsed = JSON.parse(content)

    txn = parsed.first
    assert_kind_of Array, txn["entries"]
    assert txn["entries"].size >= 2

    entry = txn["entries"].first
    assert entry.key?("id")
    assert entry.key?("account_id")
    assert entry.key?("account_name")
    assert entry.key?("amount")
    assert entry.key?("formatted_amount")
    assert entry.key?("entry_type")
  end

  test "content returns transactions ordered by date descending" do
    content = @resource.content
    parsed = JSON.parse(content)

    dates = parsed.map { |txn| Date.parse(txn["date"]) }
    assert_equal dates.sort.reverse, dates
  end

  test "content limits to 20 transactions" do
    content = @resource.content
    parsed = JSON.parse(content)

    assert parsed.size <= 20
  end

  test "content includes the most recent transaction" do
    content = @resource.content
    parsed = JSON.parse(content)

    # Coffee shop visit is the most recent in fixtures
    descriptions = parsed.map { |txn| txn["description"] }
    assert_includes descriptions, "Coffee shop visit"
  end

  test "entry has valid entry_type" do
    content = @resource.content
    parsed = JSON.parse(content)

    txn = parsed.first
    txn["entries"].each do |entry|
      assert_includes %w[debit credit], entry["entry_type"]
    end
  end

  test "transaction entries have matching account names" do
    content = @resource.content
    parsed = JSON.parse(content)

    salary_txn = parsed.find { |txn| txn["description"] == "January 2024 Salary" }
    assert salary_txn.present?

    account_names = salary_txn["entries"].map { |e| e["account_name"] }
    assert_includes account_names, "HDFC Bank Account"
    assert_includes account_names, "Salary"
  end
end
