# frozen_string_literal: true

# Service class for managing transactions with double-entry bookkeeping
# Provides CRUD operations and queries for transactions and their entries
class TransactionService
  class ValidationError < StandardError; end
  class NotFoundError < StandardError; end

  # List transactions with optional filters
  # @param filters [Hash] optional filters
  #   - :start_date [Date] filter transactions on or after this date
  #   - :end_date [Date] filter transactions on or before this date
  #   - :account_id [Integer] filter transactions involving this account
  # @return [ActiveRecord::Relation] filtered transactions ordered by date descending
  def list_transactions(filters = {})
    scope = Txn.includes(:entries).recent

    if filters[:start_date].present? && filters[:end_date].present?
      scope = scope.by_date_range(filters[:start_date], filters[:end_date])
    elsif filters[:start_date].present?
      scope = scope.where("date >= ?", filters[:start_date])
    elsif filters[:end_date].present?
      scope = scope.where("date <= ?", filters[:end_date])
    end

    if filters[:account_id].present?
      scope = scope.for_account(filters[:account_id])
    end

    scope
  end

  # Get a single transaction with all its entries
  # @param id [Integer] the transaction ID
  # @return [Txn] the transaction with entries loaded
  # @raise [NotFoundError] if transaction not found
  def get_transaction(id)
    txn = Txn.includes(entries: :account).find_by(id: id)
    raise NotFoundError, "Transaction with id #{id} not found" unless txn

    txn
  end

  # Create a new transaction with double-entry entries
  # @param params [Hash] transaction parameters
  #   - :date [Date] transaction date (required)
  #   - :description [String] transaction description (required)
  #   - :notes [String] optional notes
  #   - :metadata [Hash] optional metadata
  #   - :reference_number [String] optional reference number
  #   - :entries [Array<Hash>] array of entry hashes (required)
  #     Each entry hash: { account_id:, amount:, entry_type: }
  # @return [Txn] the created transaction
  # @raise [ValidationError] if validation fails
  def create_transaction(params)
    validate_entries_params!(params[:entries])

    ActiveRecord::Base.transaction do
      txn = Txn.new(
        date: params[:date],
        description: params[:description],
        notes: params[:notes],
        metadata: params[:metadata],
        reference_number: params[:reference_number]
      )

      params[:entries].each do |entry_params|
        txn.entries.build(
          account_id: entry_params[:account_id],
          amount: entry_params[:amount],
          entry_type: entry_params[:entry_type]
        )
      end

      unless txn.save
        raise ValidationError, txn.errors.full_messages.join(", ")
      end

      txn
    end
  end

  # Update transaction (description, notes, metadata only - entries are immutable)
  # @param id [Integer] the transaction ID
  # @param params [Hash] update parameters
  #   - :description [String] new description
  #   - :notes [String] new notes
  #   - :metadata [Hash] new metadata
  #   - :reference_number [String] new reference number
  #   - :date [Date] new date
  # @return [Txn] the updated transaction
  # @raise [NotFoundError] if transaction not found
  # @raise [ValidationError] if validation fails
  def update_transaction(id, params)
    txn = get_transaction(id)

    # Only allow updating non-entry fields
    allowed_params = params.slice(:description, :notes, :metadata, :reference_number, :date)

    unless txn.update(allowed_params)
      raise ValidationError, txn.errors.full_messages.join(", ")
    end

    txn
  end

  # Delete a transaction and its entries
  # @param id [Integer] the transaction ID
  # @return [Boolean] true if deleted successfully
  # @raise [NotFoundError] if transaction not found
  def delete_transaction(id)
    txn = get_transaction(id)
    txn.destroy!
    true
  end

  # Get all entries for an account, optionally filtered by date range
  # @param account_id [Integer] the account ID
  # @param date_range [Range, nil] optional date range
  # @return [ActiveRecord::Relation] entries for the account
  def get_entries_for_account(account_id, date_range = nil)
    scope = TransactionEntry
      .joins(:txn)
      .includes(:txn, :account)
      .where(account_id: account_id)
      .order("transactions.date DESC, transactions.created_at DESC")

    if date_range.present?
      scope = scope.where(transactions: { date: date_range })
    end

    scope
  end

  private

  # Validate entries parameters before creating transaction
  def validate_entries_params!(entries)
    if entries.blank? || !entries.is_a?(Array)
      raise ValidationError, "Entries must be an array with at least 2 entries"
    end

    if entries.size < 2
      raise ValidationError, "Transaction must have at least 2 entries"
    end

    # Calculate totals
    total_debits = 0
    total_credits = 0

    entries.each_with_index do |entry, index|
      unless entry[:account_id].present?
        raise ValidationError, "Entry #{index + 1}: account_id is required"
      end

      unless entry[:amount].present? && entry[:amount].to_i > 0
        raise ValidationError, "Entry #{index + 1}: amount must be a positive number"
      end

      unless %w[debit credit].include?(entry[:entry_type])
        raise ValidationError, "Entry #{index + 1}: entry_type must be 'debit' or 'credit'"
      end

      if entry[:entry_type] == "debit"
        total_debits += entry[:amount].to_i
      else
        total_credits += entry[:amount].to_i
      end
    end

    unless total_debits == total_credits
      raise ValidationError, "Transaction does not balance. Debits: #{total_debits}, Credits: #{total_credits}"
    end
  end
end
