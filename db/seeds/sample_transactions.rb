# frozen_string_literal: true

# Sample transaction data for development/demo
# Run with: bin/rails runner db/seeds/sample_transactions.rb

puts "Creating sample transactions..."

# Get account references
cash = Account.find_by!(name: "Cash")
salary = Account.find_by!(name: "Salary")
groceries = Account.find_by!(name: "Groceries")
dining = Account.find_by!(name: "Dining Out")
utilities = Account.find_by!(name: "Utilities")
transportation = Account.find_by!(name: "Transportation")
entertainment = Account.find_by!(name: "Entertainment")
shopping = Account.find_by!(name: "Shopping")
healthcare = Account.find_by!(name: "Healthcare")
subscriptions = Account.find_by!(name: "Subscriptions")
freelance = Account.find_by!(name: "Freelance Income")
investment_income = Account.find_by!(name: "Investment Income")
housing = Account.find_by!(name: "Housing")
petty_cash = Account.find_by!(name: "Petty Cash")
investments = Account.find_by!(name: "Investments")

# Helper to create balanced transactions
def create_transaction(date:, description:, debit_account:, credit_account:, amount_rupees:, notes: nil)
  amount_paise = (amount_rupees * 100).to_i

  txn = Txn.create!(
    date: date,
    description: description,
    notes: notes
  )

  txn.entries.create!(account: debit_account, amount: amount_paise, entry_type: "debit")
  txn.entries.create!(account: credit_account, amount: amount_paise, entry_type: "credit")

  txn
end

# Generate transactions for the last 3 months
today = Date.today
start_date = today - 90.days

# Monthly salary deposits (last 3 months)
3.times do |i|
  salary_date = (today - (i * 30).days).beginning_of_month + 1.day
  next if salary_date > today

  create_transaction(
    date: salary_date,
    description: "Monthly Salary - #{salary_date.strftime('%B %Y')}",
    debit_account: cash,
    credit_account: salary,
    amount_rupees: 85000,
    notes: "Direct deposit from employer"
  )
end

# Freelance income (sporadic)
[45, 20, 5].each do |days_ago|
  create_transaction(
    date: today - days_ago.days,
    description: "Freelance Project Payment",
    debit_account: cash,
    credit_account: freelance,
    amount_rupees: [15000, 25000, 8000, 12000].sample,
    notes: "Web development project"
  )
end

# Investment income
create_transaction(
  date: today - 15.days,
  description: "Dividend - Mutual Fund",
  debit_account: investments,
  credit_account: investment_income,
  amount_rupees: 3500,
  notes: "Quarterly dividend payout"
)

# Housing/Rent (monthly)
3.times do |i|
  rent_date = (today - (i * 30).days).beginning_of_month + 4.days
  next if rent_date > today

  create_transaction(
    date: rent_date,
    description: "Monthly Rent",
    debit_account: housing,
    credit_account: cash,
    amount_rupees: 25000,
    notes: "Apartment rent for #{rent_date.strftime('%B')}"
  )
end

# Utilities (monthly)
3.times do |i|
  bill_date = (today - (i * 30).days).beginning_of_month + 10.days
  next if bill_date > today

  create_transaction(
    date: bill_date,
    description: "Electricity Bill",
    debit_account: utilities,
    credit_account: cash,
    amount_rupees: [2500, 3200, 2800].sample
  )

  create_transaction(
    date: bill_date + 2.days,
    description: "Internet & Phone Bill",
    debit_account: utilities,
    credit_account: cash,
    amount_rupees: 1500
  )
end

# Groceries (weekly)
12.times do |i|
  grocery_date = today - (i * 7).days
  next if grocery_date < start_date

  create_transaction(
    date: grocery_date,
    description: ["BigBasket Order", "Zepto Groceries", "DMart Shopping", "More Megastore"].sample,
    debit_account: groceries,
    credit_account: cash,
    amount_rupees: rand(1500..4000),
    notes: "Weekly groceries"
  )
end

# Dining out (2-3 times per week)
30.times do |i|
  dining_date = today - rand(1..90).days
  next if dining_date < start_date

  create_transaction(
    date: dining_date,
    description: ["Swiggy Order", "Zomato Delivery", "Starbucks Coffee", "Dominos Pizza",
                  "McDonald's", "Restaurant Dinner", "Cafe Coffee Day"].sample,
    debit_account: dining,
    credit_account: cash,
    amount_rupees: rand(200..2500)
  )
end

# Transportation
20.times do |i|
  transport_date = today - rand(1..90).days
  next if transport_date < start_date

  create_transaction(
    date: transport_date,
    description: ["Ola Ride", "Uber Trip", "Metro Card Recharge", "Petrol Fill", "Rapido Bike"].sample,
    debit_account: transportation,
    credit_account: cash,
    amount_rupees: rand(100..2000)
  )
end

# Entertainment
8.times do |i|
  ent_date = today - rand(1..90).days
  next if ent_date < start_date

  create_transaction(
    date: ent_date,
    description: ["Movie Tickets - PVR", "BookMyShow Event", "Gaming Purchase", "Concert Tickets"].sample,
    debit_account: entertainment,
    credit_account: cash,
    amount_rupees: rand(500..3000)
  )
end

# Shopping
10.times do |i|
  shop_date = today - rand(1..90).days
  next if shop_date < start_date

  create_transaction(
    date: shop_date,
    description: ["Amazon Purchase", "Flipkart Order", "Myntra Shopping", "Decathlon Sports"].sample,
    debit_account: shopping,
    credit_account: cash,
    amount_rupees: rand(500..8000)
  )
end

# Healthcare
3.times do |i|
  health_date = today - rand(10..80).days

  create_transaction(
    date: health_date,
    description: ["Apollo Pharmacy", "Doctor Consultation", "Lab Tests - Thyrocare"].sample,
    debit_account: healthcare,
    credit_account: cash,
    amount_rupees: rand(300..2500)
  )
end

# Subscriptions (monthly)
3.times do |i|
  sub_date = (today - (i * 30).days).beginning_of_month + 15.days
  next if sub_date > today

  create_transaction(
    date: sub_date,
    description: "Netflix Subscription",
    debit_account: subscriptions,
    credit_account: cash,
    amount_rupees: 649
  )

  create_transaction(
    date: sub_date + 1.day,
    description: "Spotify Premium",
    debit_account: subscriptions,
    credit_account: cash,
    amount_rupees: 119
  )

  create_transaction(
    date: sub_date + 2.days,
    description: "Amazon Prime",
    debit_account: subscriptions,
    credit_account: cash,
    amount_rupees: 299
  )
end

# Transfer some money to petty cash
create_transaction(
  date: today - 10.days,
  description: "ATM Withdrawal - Petty Cash",
  debit_account: petty_cash,
  credit_account: cash,
  amount_rupees: 5000,
  notes: "Small expenses fund"
)

# Investment
create_transaction(
  date: today - 25.days,
  description: "SIP Investment - Mutual Fund",
  debit_account: investments,
  credit_account: cash,
  amount_rupees: 10000,
  notes: "Monthly SIP"
)

puts "Sample transactions created!"
puts "Total transactions: #{Txn.count}"
puts "Total entries: #{TransactionEntry.count}"

# Summary by account type
puts "\nAccount Balances:"
Account.includes(:account_type).active.order("account_types.name, accounts.name").each do |account|
  balance = account.balance
  next if balance == 0
  puts "  #{account.account_type.name.ljust(10)} | #{account.name.ljust(25)} | #{account.formatted_balance}"
end
