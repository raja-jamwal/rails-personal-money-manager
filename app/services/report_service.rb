# frozen_string_literal: true

# Service for generating financial reports
# All amounts are in paise (smallest currency unit)
class ReportService
  # Generate a balance sheet showing assets, liabilities, equity, and net worth
  # Returns structured data with account details and totals
  def balance_sheet
    assets_data = build_account_section(Account.assets)
    liabilities_data = build_account_section(Account.liabilities)
    equity_data = build_account_section(Account.equity)

    # Net worth = Assets - Liabilities
    net_worth = assets_data[:total] - liabilities_data[:total]

    {
      assets: assets_data,
      liabilities: liabilities_data,
      equity: equity_data,
      net_worth: net_worth
    }
  end

  # Generate an income statement for a date range
  # Shows income vs expenses and net income/loss
  #
  # @param start_date [Date] Start of the reporting period
  # @param end_date [Date] End of the reporting period
  # @return [Hash] Income statement data
  def income_statement(start_date, end_date)
    income_data = build_period_account_section(Account.income, start_date, end_date)
    expense_data = build_period_account_section(Account.expenses, start_date, end_date)

    # Net income = Income - Expenses
    net_income = income_data[:total] - expense_data[:total]

    {
      period: {
        start_date: start_date,
        end_date: end_date
      },
      income: income_data,
      expenses: expense_data,
      net_income: net_income
    }
  end

  # Generate a summary for a specific account
  # Optionally filtered by date range
  #
  # @param account_id [Integer] The account ID
  # @param start_date [Date, nil] Optional start date filter
  # @param end_date [Date, nil] Optional end date filter
  # @return [Hash] Account summary with transaction details
  def account_summary(account_id, start_date = nil, end_date = nil)
    account = Account.find(account_id)
    entries = account.transaction_entries.joins(:txn)

    # Apply date filter if provided
    if start_date && end_date
      entries = entries.where(transactions: { date: start_date..end_date })
    elsif start_date
      entries = entries.where('transactions.date >= ?', start_date)
    elsif end_date
      entries = entries.where('transactions.date <= ?', end_date)
    end

    entries = entries.order('transactions.date ASC, transactions.created_at ASC')

    total_debits = entries.where(entry_type: 'debit').sum(:amount)
    total_credits = entries.where(entry_type: 'credit').sum(:amount)

    # Calculate balance based on account type
    if account.debit_balance?
      balance = total_debits - total_credits
    else
      balance = total_credits - total_debits
    end

    transactions = entries.includes(:txn).map do |entry|
      {
        id: entry.txn.id,
        date: entry.txn.date,
        description: entry.txn.description,
        entry_type: entry.entry_type,
        amount: entry.amount,
        balance_effect: entry.balance_effect
      }
    end

    {
      account: {
        id: account.id,
        name: account.name,
        type: account.account_type.name,
        currency: account.currency
      },
      period: {
        start_date: start_date,
        end_date: end_date
      },
      summary: {
        total_debits: total_debits,
        total_credits: total_credits,
        balance: balance,
        transaction_count: transactions.size
      },
      transactions: transactions
    }
  end

  # Generate a trial balance listing all accounts with debit/credit balances
  # In a balanced system, total debits should equal total credits
  #
  # @return [Hash] Trial balance with all accounts and totals
  def trial_balance
    accounts_data = []
    total_debits = 0
    total_credits = 0

    Account.includes(:account_type).find_each do |account|
      debits = account.transaction_entries.where(entry_type: 'debit').sum(:amount)
      credits = account.transaction_entries.where(entry_type: 'credit').sum(:amount)

      # Skip accounts with no activity
      next if debits.zero? && credits.zero?

      # Determine debit or credit balance based on account type
      if account.debit_balance?
        # Debit-normal accounts: show positive balance as debit
        net = debits - credits
        if net >= 0
          debit_balance = net
          credit_balance = 0
        else
          debit_balance = 0
          credit_balance = net.abs
        end
      else
        # Credit-normal accounts: show positive balance as credit
        net = credits - debits
        if net >= 0
          debit_balance = 0
          credit_balance = net
        else
          debit_balance = net.abs
          credit_balance = 0
        end
      end

      total_debits += debit_balance
      total_credits += credit_balance

      accounts_data << {
        id: account.id,
        name: account.name,
        type: account.account_type.name,
        debit_balance: debit_balance,
        credit_balance: credit_balance
      }
    end

    # Sort by account type, then by name
    type_order = {
      AccountType::ASSET => 1,
      AccountType::LIABILITY => 2,
      AccountType::EQUITY => 3,
      AccountType::INCOME => 4,
      AccountType::EXPENSE => 5
    }

    accounts_data.sort_by! { |a| [type_order[a[:type]] || 99, a[:name]] }

    {
      accounts: accounts_data,
      totals: {
        total_debits: total_debits,
        total_credits: total_credits,
        difference: total_debits - total_credits,
        is_balanced: total_debits == total_credits
      }
    }
  end

  private

  # Build account section data for balance sheet (uses current balances)
  def build_account_section(accounts_scope)
    accounts = accounts_scope.includes(:account_type).map do |account|
      {
        id: account.id,
        name: account.name,
        balance: account.balance,
        currency: account.currency
      }
    end

    total = accounts.sum { |a| a[:balance] }

    {
      accounts: accounts,
      total: total
    }
  end

  # Build account section for income statement (uses period balances)
  def build_period_account_section(accounts_scope, start_date, end_date)
    accounts = accounts_scope.includes(:account_type).map do |account|
      period_balance = calculate_period_balance(account, start_date, end_date)

      {
        id: account.id,
        name: account.name,
        balance: period_balance,
        currency: account.currency
      }
    end

    # Filter out accounts with zero balance
    accounts.reject! { |a| a[:balance].zero? }

    total = accounts.sum { |a| a[:balance] }

    {
      accounts: accounts,
      total: total
    }
  end

  # Calculate account balance for a specific period
  def calculate_period_balance(account, start_date, end_date)
    entries = account.transaction_entries.joins(:txn)
                     .where(transactions: { date: start_date..end_date })

    debits = entries.where(entry_type: 'debit').sum(:amount)
    credits = entries.where(entry_type: 'credit').sum(:amount)

    if account.debit_balance?
      debits - credits
    else
      credits - debits
    end
  end
end
