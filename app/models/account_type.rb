# Represents the type of an account (Asset, Liability, Income, Expense, Equity)
# Each type has a normal balance (debit or credit) that determines how balances are calculated
class AccountType < ApplicationRecord
  has_many :accounts, dependent: :restrict_with_error

  validates :name, presence: true, uniqueness: true
  validates :normal_balance, presence: true, inclusion: { in: %w[debit credit] }

  # Standard account types
  ASSET = 'Asset'.freeze
  LIABILITY = 'Liability'.freeze
  INCOME = 'Income'.freeze
  EXPENSE = 'Expense'.freeze
  EQUITY = 'Equity'.freeze

  scope :asset, -> { find_by(name: ASSET) }
  scope :liability, -> { find_by(name: LIABILITY) }
  scope :income, -> { find_by(name: INCOME) }
  scope :expense, -> { find_by(name: EXPENSE) }
  scope :equity, -> { find_by(name: EQUITY) }

  scope :debit_types, -> { where(normal_balance: 'debit') }
  scope :credit_types, -> { where(normal_balance: 'credit') }

  def debit_balance?
    normal_balance == 'debit'
  end

  def credit_balance?
    normal_balance == 'credit'
  end
end
