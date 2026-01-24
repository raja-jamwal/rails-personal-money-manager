# Represents a financial transaction with double-entry bookkeeping
# Each transaction must have at least 2 entries where total debits = total credits
#
# Note: Named 'Txn' to avoid conflict with ActiveRecord's 'transaction' method
# Maps to 'transactions' table
class Txn < ApplicationRecord
  self.table_name = 'transactions'

  has_many :entries, class_name: 'TransactionEntry', foreign_key: 'txn_id', inverse_of: :txn, dependent: :destroy

  validates :date, presence: true
  validates :description, presence: true
  validate :entries_must_balance, if: -> { entries.present? }
  validate :must_have_at_least_two_entries, if: -> { entries.present? }

  accepts_nested_attributes_for :entries, allow_destroy: true

  scope :recent, -> { order(date: :desc, created_at: :desc) }
  scope :by_date_range, ->(start_date, end_date) { where(date: start_date..end_date) }
  scope :for_account, ->(account_id) { joins(:entries).where(transaction_entries: { account_id: account_id }).distinct }

  # Check if this transaction is balanced (debits = credits)
  def balanced?
    total_debits == total_credits
  end

  def total_debits
    entries.select(&:debit?).sum(&:amount)
  end

  def total_credits
    entries.select(&:credit?).sum(&:amount)
  end

  # Total amount of the transaction (sum of debits or credits, they should be equal)
  def amount
    total_debits
  end

  def formatted_amount
    "INR #{format('%.2f', amount / 100.0)}"
  end

  # Get the parsed metadata hash
  def metadata_hash
    metadata.presence || {}
  end

  private

  def entries_must_balance
    return if entries.empty?

    unless balanced?
      errors.add(:base, "Transaction does not balance. Debits: #{total_debits}, Credits: #{total_credits}")
    end
  end

  def must_have_at_least_two_entries
    if entries.reject(&:marked_for_destruction?).size < 2
      errors.add(:base, 'Transaction must have at least 2 entries')
    end
  end
end
