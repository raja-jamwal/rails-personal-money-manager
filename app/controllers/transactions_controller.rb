# frozen_string_literal: true

# Controller for managing transactions with double-entry bookkeeping
# Handles CRUD operations for transactions (Txn model)
class TransactionsController < ApplicationController
  before_action :set_transaction, only: %i[show edit update destroy]
  before_action :load_accounts, only: %i[new create edit]

  def index
    @filters = filter_params
    @transactions = transaction_service.list_transactions(@filters)
    @accounts = Account.active.order(:name)
  end

  def show
    # Transaction is loaded by before_action
  end

  def new
    @transaction = Txn.new(date: Date.current)
    # Initialize with 2 empty entries for the form
    2.times { @transaction.entries.build }
  end

  def create
    entries = build_entries_from_params

    begin
      @transaction = transaction_service.create_transaction(
        date: transaction_params[:date],
        description: transaction_params[:description],
        notes: transaction_params[:notes],
        reference_number: transaction_params[:reference_number],
        entries: entries
      )
      redirect_to transaction_path(@transaction), notice: "Transaction was successfully created."
    rescue TransactionService::ValidationError => e
      @transaction = Txn.new(transaction_params.except(:entries_attributes))
      rebuild_entries_from_params
      flash.now[:alert] = e.message
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    # Transaction is loaded by before_action
    # Entries are immutable, so we only allow editing metadata
  end

  def update
    begin
      transaction_service.update_transaction(
        @transaction.id,
        description: transaction_params[:description],
        notes: transaction_params[:notes],
        date: transaction_params[:date],
        reference_number: transaction_params[:reference_number]
      )
      redirect_to transaction_path(@transaction), notice: "Transaction was successfully updated."
    rescue TransactionService::ValidationError => e
      flash.now[:alert] = e.message
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    transaction_service.delete_transaction(@transaction.id)
    redirect_to transactions_path, notice: "Transaction was successfully deleted."
  rescue TransactionService::NotFoundError => e
    redirect_to transactions_path, alert: e.message
  end

  private

  def set_transaction
    @transaction = transaction_service.get_transaction(params[:id])
  rescue TransactionService::NotFoundError
    redirect_to transactions_path, alert: "Transaction not found."
  end

  def load_accounts
    @accounts = Account.active.includes(:account_type).order(:name)
  end

  def transaction_service
    @transaction_service ||= TransactionService.new
  end

  def transaction_params
    params.require(:txn).permit(
      :date, :description, :notes, :reference_number,
      entries_attributes: [:account_id, :amount, :entry_type, :_destroy]
    )
  end

  def filter_params
    filters = {}
    filters[:start_date] = Date.parse(params[:start_date]) if params[:start_date].present?
    filters[:end_date] = Date.parse(params[:end_date]) if params[:end_date].present?
    filters[:account_id] = params[:account_id].to_i if params[:account_id].present?
    filters
  rescue ArgumentError
    # Invalid date format, ignore filters
    {}
  end

  def build_entries_from_params
    entries_attrs = transaction_params[:entries_attributes]
    return [] unless entries_attrs

    entries_attrs.values.reject { |e| e[:_destroy] == "1" }.map do |entry|
      {
        account_id: entry[:account_id].to_i,
        amount: parse_amount(entry[:amount]),
        entry_type: entry[:entry_type]
      }
    end.reject { |e| e[:account_id].zero? || e[:amount].zero? }
  end

  def rebuild_entries_from_params
    entries_attrs = transaction_params[:entries_attributes]
    return unless entries_attrs

    entries_attrs.values.reject { |e| e[:_destroy] == "1" }.each do |entry|
      @transaction.entries.build(
        account_id: entry[:account_id],
        amount: parse_amount(entry[:amount]),
        entry_type: entry[:entry_type]
      )
    end

    # Ensure at least 2 entries
    (2 - @transaction.entries.size).times { @transaction.entries.build } if @transaction.entries.size < 2
  end

  # Parse amount from user input (rupees with optional paise) to paise
  def parse_amount(amount_str)
    return 0 if amount_str.blank?

    # Handle string input - convert rupees to paise
    amount = amount_str.to_s.gsub(/[^\d.]/, "").to_f
    (amount * 100).round
  end
end
