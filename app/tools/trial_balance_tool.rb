# frozen_string_literal: true

# MCP tool for generating trial balance reports
# Lists all accounts with debit/credit balances to verify the books are balanced
class TrialBalanceTool < ApplicationTool
  tool_name "trial_balance"
  description "Generate trial balance report showing all accounts with debit/credit balances"

  def call
    ReportService.new.trial_balance
  end
end
