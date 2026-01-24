# frozen_string_literal: true

# MCP Resource for financial summary overview
# Provides read-only access to aggregated financial data for AI clients
class FinancialSummaryResource < ApplicationResource
  resource_name "financial_summary"
  uri "financial://summary"
  description "Quick financial overview including total assets, liabilities, net worth, and recent activity"
  mime_type "application/json"

  RECENT_ACTIVITY_DAYS = 30

  def content
    {
      total_assets: total_assets,
      total_liabilities: total_liabilities,
      net_worth: net_worth,
      formatted_total_assets: format_amount(total_assets),
      formatted_total_liabilities: format_amount(total_liabilities),
      formatted_net_worth: format_amount(net_worth),
      recent_activity: recent_activity,
      generated_at: Time.current.iso8601
    }.to_json
  end

  private

  def total_assets
    @total_assets ||= Account.active.assets.sum(&:balance)
  end

  def total_liabilities
    @total_liabilities ||= Account.active.liabilities.sum(&:balance)
  end

  def net_worth
    total_assets - total_liabilities
  end

  def recent_activity
    start_date = RECENT_ACTIVITY_DAYS.days.ago.to_date
    end_date = Date.current
    recent_transactions = Txn.by_date_range(start_date, end_date)

    {
      period_days: RECENT_ACTIVITY_DAYS,
      start_date: start_date.to_s,
      end_date: end_date.to_s,
      transaction_count: recent_transactions.count,
      total_income: calculate_total_income(start_date, end_date),
      total_expenses: calculate_total_expenses(start_date, end_date),
      formatted_total_income: format_amount(calculate_total_income(start_date, end_date)),
      formatted_total_expenses: format_amount(calculate_total_expenses(start_date, end_date))
    }
  end

  def calculate_total_income(start_date, end_date)
    income_accounts = Account.active.income
    income_accounts.sum do |account|
      account.transaction_entries
             .joins(:txn)
             .where(transactions: { date: start_date..end_date })
             .where(entry_type: 'credit')
             .sum(:amount)
    end
  end

  def calculate_total_expenses(start_date, end_date)
    expense_accounts = Account.active.expenses
    expense_accounts.sum do |account|
      account.transaction_entries
             .joins(:txn)
             .where(transactions: { date: start_date..end_date })
             .where(entry_type: 'debit')
             .sum(:amount)
    end
  end
end
