# frozen_string_literal: true

# MCP tool for generating balance sheet reports
# Shows assets, liabilities, equity and net worth
class BalanceSheetTool < ApplicationTool
  tool_name "balance_sheet"
  description "Generate a balance sheet showing assets, liabilities, equity and net worth"

  def call
    ReportService.new.balance_sheet
  end
end
