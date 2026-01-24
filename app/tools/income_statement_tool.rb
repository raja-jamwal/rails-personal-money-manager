# frozen_string_literal: true

# MCP tool for generating income statement reports
# Shows income vs expenses for a specified period
class IncomeStatementTool < ApplicationTool
  tool_name "income_statement"
  description "Generate income statement showing income vs expenses for a period"

  arguments do
    required(:start_date).filled(:string).description("Start date (YYYY-MM-DD)")
    required(:end_date).filled(:string).description("End date (YYYY-MM-DD)")
  end

  def call(start_date:, end_date:)
    ReportService.new.income_statement(Date.parse(start_date), Date.parse(end_date))
  end
end
