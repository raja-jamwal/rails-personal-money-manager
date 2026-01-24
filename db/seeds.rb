# Seed data for Personal Money Manager
# Creates account types and default accounts for personal finance

puts "Seeding account types..."

# Create account types with their normal balances
account_types = [
  { name: 'Asset', normal_balance: 'debit', classification: 'balance_sheet' },
  { name: 'Liability', normal_balance: 'credit', classification: 'balance_sheet' },
  { name: 'Equity', normal_balance: 'credit', classification: 'balance_sheet' },
  { name: 'Income', normal_balance: 'credit', classification: 'income_statement' },
  { name: 'Expense', normal_balance: 'debit', classification: 'income_statement' }
]

account_types.each do |type_attrs|
  AccountType.find_or_create_by!(name: type_attrs[:name]) do |type|
    type.normal_balance = type_attrs[:normal_balance]
    type.classification = type_attrs[:classification]
  end
end

puts "Created #{AccountType.count} account types"

# Get account type references
asset_type = AccountType.find_by!(name: 'Asset')
liability_type = AccountType.find_by!(name: 'Liability')
equity_type = AccountType.find_by!(name: 'Equity')
income_type = AccountType.find_by!(name: 'Income')
expense_type = AccountType.find_by!(name: 'Expense')

puts "Seeding default accounts..."

# Default Asset accounts
asset_accounts = [
  { name: 'Cash', description: 'Physical cash on hand' },
  { name: 'Petty Cash', description: 'Small cash reserves for minor expenses' },
  { name: 'Investments', description: 'Stocks, bonds, mutual funds, retirement accounts' },
  { name: 'Receivables', description: 'Money owed to you by others' },
  { name: 'Fixed Assets', description: 'Property, vehicles, valuable items' }
]

asset_accounts.each do |account_attrs|
  Account.find_or_create_by!(name: account_attrs[:name], account_type: asset_type) do |account|
    account.description = account_attrs[:description]
  end
end

# Default Liability accounts
liability_accounts = [
  { name: 'Tax Payable', description: 'Taxes owed' },
  { name: 'Other Payables', description: 'Money you owe to others' }
]

liability_accounts.each do |account_attrs|
  Account.find_or_create_by!(name: account_attrs[:name], account_type: liability_type) do |account|
    account.description = account_attrs[:description]
  end
end

# Default Equity accounts
equity_accounts = [
  { name: 'Opening Balance Equity', description: 'Used when setting initial balances' },
  { name: 'Retained Earnings', description: 'Accumulated savings/net worth' }
]

equity_accounts.each do |account_attrs|
  Account.find_or_create_by!(name: account_attrs[:name], account_type: equity_type) do |account|
    account.description = account_attrs[:description]
  end
end

# Default Income accounts
income_accounts = [
  { name: 'Salary', description: 'Employment income' },
  { name: 'Freelance Income', description: 'Contract/gig work income' },
  { name: 'Investment Income', description: 'Dividends, interest, capital gains' },
  { name: 'Rental Income', description: 'Property rental earnings' },
  { name: 'Gifts Received', description: 'Monetary gifts' },
  { name: 'Other Income', description: 'Miscellaneous income' }
]

income_accounts.each do |account_attrs|
  Account.find_or_create_by!(name: account_attrs[:name], account_type: income_type) do |account|
    account.description = account_attrs[:description]
  end
end

# Default Expense accounts
expense_accounts = [
  { name: 'Housing', description: 'Rent, mortgage payments, repairs' },
  { name: 'Utilities', description: 'Electricity, water, gas, internet' },
  { name: 'Groceries', description: 'Food and household supplies' },
  { name: 'Transportation', description: 'Fuel, public transit, car maintenance' },
  { name: 'Healthcare', description: 'Medical, dental, prescriptions' },
  { name: 'Insurance', description: 'Health, auto, home, life insurance' },
  { name: 'Dining Out', description: 'Restaurants, takeout, food delivery' },
  { name: 'Entertainment', description: 'Movies, streaming, hobbies' },
  { name: 'Shopping', description: 'Clothing, electronics, personal items' },
  { name: 'Travel', description: 'Vacations, trips' },
  { name: 'Education', description: 'Courses, books, tuition' },
  { name: 'Personal Care', description: 'Haircuts, gym, wellness' },
  { name: 'Subscriptions', description: 'Monthly services' },
  { name: 'Bank Fees', description: 'Account fees, ATM charges' },
  { name: 'Taxes', description: 'Income tax, property tax' },
  { name: 'Gifts Given', description: 'Presents, donations' },
  { name: 'Miscellaneous', description: 'Uncategorized expenses' }
]

expense_accounts.each do |account_attrs|
  Account.find_or_create_by!(name: account_attrs[:name], account_type: expense_type) do |account|
    account.description = account_attrs[:description]
  end
end

puts "Created #{Account.count} accounts"
puts "  - Assets: #{Account.assets.count}"
puts "  - Liabilities: #{Account.liabilities.count}"
puts "  - Equity: #{Account.equity.count}"
puts "  - Income: #{Account.income.count}"
puts "  - Expenses: #{Account.expenses.count}"

puts "Seeding complete!"
