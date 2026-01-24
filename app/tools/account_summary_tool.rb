# frozen_string_literal: true

# MCP tool for generating account transaction summaries
# Shows transaction details and totals for a specific account
class AccountSummaryTool < ApplicationTool
  tool_name "account_summary"
  description "Get account transaction summary with optional date filtering"

  arguments do
    required(:account_id).filled(:integer).description("The account ID to summarize")
    optional(:start_date).maybe(:string).description("Start date filter (YYYY-MM-DD)")
    optional(:end_date).maybe(:string).description("End date filter (YYYY-MM-DD)")
  end

  def call(account_id:, start_date: nil, end_date: nil)
    parsed_start = start_date ? Date.parse(start_date) : nil
    parsed_end = end_date ? Date.parse(end_date) : nil

    ReportService.new.account_summary(account_id, parsed_start, parsed_end)
  end
end
