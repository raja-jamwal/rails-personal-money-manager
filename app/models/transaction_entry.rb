# Represents a single debit or credit entry within a transaction
# Part of double-entry bookkeeping - each transaction has multiple entries
class TransactionEntry < ApplicationRecord
  belongs_to :txn, class_name: 'Txn', foreign_key: 'txn_id', inverse_of: :entries
  belongs_to :account

  validates :amount, presence: true, numericality: { greater_than: 0 }
  validates :entry_type, presence: true, inclusion: { in: %w[debit credit] }

  scope :debits, -> { where(entry_type: 'debit') }
  scope :credits, -> { where(entry_type: 'credit') }
  scope :for_account, ->(account_id) { where(account_id: account_id) }
  scope :recent, -> { joins(:txn).order('transactions.date DESC, transactions.created_at DESC') }

  def debit?
    entry_type == 'debit'
  end

  def credit?
    entry_type == 'credit'
  end

  def formatted_amount
    "#{account.currency} #{format('%.2f', amount / 100.0)}"
  end

  # Effect on account balance (positive or negative depending on account type and entry type)
  def balance_effect
    if account.account_type.debit_balance?
      debit? ? amount : -amount
    else
      credit? ? amount : -amount
    end
  end
end
