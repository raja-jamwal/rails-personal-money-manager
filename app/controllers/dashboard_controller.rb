# frozen_string_literal: true

# Main dashboard controller for the Personal Money Manager
# Displays financial overview including net worth, recent transactions, and monthly stats
class DashboardController < ApplicationController
  def index
    @report_service = ReportService.new

    # Get balance sheet for net worth calculation
    balance_sheet = @report_service.balance_sheet
    @net_worth = balance_sheet[:net_worth]
    @total_assets = balance_sheet[:assets][:total]
    @total_liabilities = balance_sheet[:liabilities][:total]

    # Get income statement for current month
    @current_month_start = Date.current.beginning_of_month
    @current_month_end = Date.current.end_of_month
    income_statement = @report_service.income_statement(@current_month_start, @current_month_end)
    @total_income = income_statement[:income][:total]
    @total_expenses = income_statement[:expenses][:total]

    # Get recent transactions (last 10)
    @recent_transactions = Txn.includes(entries: :account)
                              .recent
                              .limit(10)
  end

  private

  # Helper to format amount from paise to rupees
  def format_amount(amount_in_paise)
    amount_in_rupees = amount_in_paise / 100.0
    format('%.2f', amount_in_rupees)
  end
  helper_method :format_amount
end
