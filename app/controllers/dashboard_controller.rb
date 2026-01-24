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

    # Chart data
    @expense_chart_data = build_expense_chart_data(income_statement)
    @income_chart_data = build_income_chart_data(income_statement)
    @monthly_trend_data = build_monthly_trend_data
  end

  private

  # Helper to format amount from paise to rupees
  def format_amount(amount_in_paise)
    amount_in_rupees = amount_in_paise / 100.0
    format("%.2f", amount_in_rupees)
  end
  helper_method :format_amount

  def build_expense_chart_data(income_statement)
    accounts = income_statement[:expenses][:accounts].reject { |a| a[:balance] == 0 }
    {
      labels: accounts.map { |a| a[:name] },
      datasets: [{
        data: accounts.map { |a| a[:balance] / 100.0 },
        backgroundColor: chart_colors(accounts.size)
      }]
    }
  end

  def build_income_chart_data(income_statement)
    accounts = income_statement[:income][:accounts].reject { |a| a[:balance] == 0 }
    {
      labels: accounts.map { |a| a[:name] },
      datasets: [{
        data: accounts.map { |a| a[:balance] / 100.0 },
        backgroundColor: ["#10B981", "#34D399", "#6EE7B7", "#A7F3D0"]
      }]
    }
  end

  def build_monthly_trend_data
    months = []
    income_data = []
    expense_data = []

    6.times do |i|
      month_date = i.months.ago
      start_date = month_date.beginning_of_month
      end_date = month_date.end_of_month

      statement = @report_service.income_statement(start_date, end_date)
      months.unshift(start_date.strftime("%b %Y"))
      income_data.unshift(statement[:income][:total] / 100.0)
      expense_data.unshift(statement[:expenses][:total] / 100.0)
    end

    {
      labels: months,
      datasets: [
        {
          label: "Income",
          data: income_data,
          borderColor: "#10B981",
          backgroundColor: "rgba(16, 185, 129, 0.1)",
          fill: true,
          tension: 0.3
        },
        {
          label: "Expenses",
          data: expense_data,
          borderColor: "#EF4444",
          backgroundColor: "rgba(239, 68, 68, 0.1)",
          fill: true,
          tension: 0.3
        }
      ]
    }
  end

  def chart_colors(count)
    colors = [
      "#3B82F6", "#EF4444", "#F59E0B", "#10B981", "#8B5CF6",
      "#EC4899", "#06B6D4", "#84CC16", "#F97316", "#6366F1",
      "#14B8A6", "#A855F7", "#0EA5E9", "#22C55E", "#E11D48"
    ]
    colors.take([count, colors.size].min)
  end
end
