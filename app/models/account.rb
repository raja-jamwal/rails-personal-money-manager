# Represents a financial account (bank account, expense category, income source, etc.)
# Each account belongs to an account type which determines its behavior
class Account < ApplicationRecord
  belongs_to :account_type
  has_many :transaction_entries, dependent: :restrict_with_error

  validates :name, presence: true
  validates :currency, presence: true

  scope :active, -> { where(is_active: true) }
  scope :inactive, -> { where(is_active: false) }

  # Scopes by account type
  scope :assets, -> { joins(:account_type).where(account_types: { name: AccountType::ASSET }) }
  scope :liabilities, -> { joins(:account_type).where(account_types: { name: AccountType::LIABILITY }) }
  scope :income, -> { joins(:account_type).where(account_types: { name: AccountType::INCOME }) }
  scope :expenses, -> { joins(:account_type).where(account_types: { name: AccountType::EXPENSE }) }
  scope :equity, -> { joins(:account_type).where(account_types: { name: AccountType::EQUITY }) }

  # Calculate the current balance of this account
  # For debit-normal accounts (Asset, Expense): balance = debits - credits
  # For credit-normal accounts (Liability, Income, Equity): balance = credits - debits
  def balance
    debits = transaction_entries.where(entry_type: 'debit').sum(:amount)
    credits = transaction_entries.where(entry_type: 'credit').sum(:amount)

    if account_type.debit_balance?
      debits - credits
    else
      credits - debits
    end
  end

  # Balance formatted as currency string
  def formatted_balance
    amount = balance / 100.0
    "#{currency} #{format('%.2f', amount)}"
  end

  def debit_balance?
    account_type.debit_balance?
  end

  def credit_balance?
    account_type.credit_balance?
  end

  def asset?
    account_type.name == AccountType::ASSET
  end

  def liability?
    account_type.name == AccountType::LIABILITY
  end

  def income?
    account_type.name == AccountType::INCOME
  end

  def expense?
    account_type.name == AccountType::EXPENSE
  end

  def equity?
    account_type.name == AccountType::EQUITY
  end

  def deactivate!
    update!(is_active: false)
  end

  def activate!
    update!(is_active: true)
  end
end
