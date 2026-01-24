# frozen_string_literal: true

# Controller for generating and displaying financial reports
class ReportsController < ApplicationController
  before_action :set_report_service

  # GET /reports
  # Reports landing page with links to all reports
  def index
  end

  # GET /reports/balance_sheet
  # Shows assets, liabilities, equity, and net worth
  def balance_sheet
    @report = @report_service.balance_sheet
  end

  # GET /reports/income_statement
  # Shows income vs expenses for a date range
  def income_statement
    @start_date = parse_date(params[:start_date], Date.current.beginning_of_month)
    @end_date = parse_date(params[:end_date], Date.current)

    @report = @report_service.income_statement(@start_date, @end_date)
  end

  # GET /reports/trial_balance
  # Shows all accounts with debit/credit columns
  def trial_balance
    @report = @report_service.trial_balance
  end

  # GET /reports/account_summary
  # Shows detailed account information with transactions
  def account_summary
    @accounts = Account.includes(:account_type).order(:name)

    if params[:account_id].present?
      @start_date = parse_date(params[:start_date], nil)
      @end_date = parse_date(params[:end_date], nil)

      @report = @report_service.account_summary(
        params[:account_id].to_i,
        @start_date,
        @end_date
      )
    end
  end

  private

  def set_report_service
    @report_service = ReportService.new
  end

  # Parse date from params with optional default
  def parse_date(date_string, default)
    return default if date_string.blank?

    Date.parse(date_string)
  rescue ArgumentError
    default
  end
end
