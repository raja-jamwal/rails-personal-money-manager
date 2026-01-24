# Personal Money Manager - Requirements Document

## Overview

A personal finance management application built with Ruby on Rails, designed as an **MCP-first** application. The primary interface is through Model Context Protocol (MCP), allowing AI assistants to manage your finances through natural language. A minimal web UI provides visual dashboards and reports.

## Core Concepts

### MCP-First Architecture
- **Primary Interface**: MCP tools and resources
- **Secondary Interface**: Minimal web UI for dashboards/reports
- All accounting operations available as MCP tools
- AI clients (Claude, etc.) connect to local MCP server
- Users interact through natural language via their preferred AI assistant

### Local-First Design
- Single-user application running locally
- No authentication overhead
- All data stored in local SQLite database
- Complete privacy - your data stays on your machine

### Double-Entry Accounting (Simplified)
- Adopts double-entry bookkeeping principles for accuracy
- Every transaction affects at least two accounts (debit and credit)
- Ensures books always balance

---

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                      AI Clients                             │
│  (Claude Desktop, Claude Code, Cursor, Custom Clients)      │
└─────────────────────┬───────────────────────────────────────┘
                      │ MCP Protocol (JSON-RPC over SSE)
                      ▼
┌─────────────────────────────────────────────────────────────┐
│                 Rails Application                           │
│  ┌───────────────────────────────────────────────────────┐  │
│  │                MCP Server Layer                       │  │
│  │  ┌─────────────┐  ┌─────────────┐  ┌──────────────┐   │  │
│  │  │   Tools     │  │  Resources  │  │   Prompts    │   │  │
│  │  │ (Operations)│  │ (Read Data) │  │ (Templates)  │   │  │
│  │  └──────┬──────┘  └──────┬──────┘  └──────┬───────┘   │  │
│  └─────────┼────────────────┼────────────────┼───────────┘  │
│            └────────────────┼────────────────┘              │
│                             ▼                               │
│  ┌───────────────────────────────────────────────────────┐  │
│  │              Service Layer (Business Logic)           │  │
│  │  AccountService, TransactionService, ReportService    │  │
│  └───────────────────────────┬───────────────────────────┘  │
│                              ▼                              │
│  ┌───────────────────────────────────────────────────────┐  │
│  │                    Models (ActiveRecord)              │  │
│  │     Account, Transaction, TransactionEntry, etc.      │  │
│  └───────────────────────────┬───────────────────────────┘  │
│                              ▼                              │
│  ┌───────────────────────────────────────────────────────┐  │
│  │                   SQLite Database                     │  │
│  └───────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────┘
```

---

## MCP Interface (Primary)

### Tools (Operations)

All write operations and queries are exposed as MCP tools.

#### Account Management Tools

| Tool | Arguments | Description |
|------|-----------|-------------|
| `list_accounts` | `type?` (Asset/Liability/Income/Expense/Equity) | List all accounts, optionally filtered by type |
| `get_account` | `id` | Get account details with current balance |
| `create_account` | `name`, `type`, `description?`, `currency?` | Create a new account |
| `update_account` | `id`, `name?`, `description?`, `is_active?` | Update account details |
| `deactivate_account` | `id` | Soft-delete an account |
| `set_opening_balance` | `account_id`, `amount`, `date` | Set opening balance for an account |

#### Transaction Tools

| Tool | Arguments | Description |
|------|-----------|-------------|
| `list_transactions` | `from_date?`, `to_date?`, `account_id?`, `limit?` | List transactions with filters |
| `get_transaction` | `id` | Get transaction with all entries |
| `create_transaction` | `date`, `description`, `entries[]`, `notes?`, `metadata?` | Create transaction with multiple entries |
| `record_expense` | `date`, `description`, `amount`, `expense_account_id`, `payment_account_id`, `notes?`, `metadata?` | Simplified: record an expense |
| `record_income` | `date`, `description`, `amount`, `income_account_id`, `deposit_account_id`, `notes?`, `metadata?` | Simplified: record income |
| `record_transfer` | `date`, `description`, `amount`, `from_account_id`, `to_account_id`, `notes?`, `metadata?` | Simplified: transfer between accounts |
| `update_transaction` | `id`, `date?`, `description?` | Update transaction details |
| `delete_transaction` | `id` | Delete a transaction and its entries |

#### Reporting Tools

| Tool | Arguments | Description |
|------|-----------|-------------|
| `get_balance_sheet` | `as_of_date?` | Assets, Liabilities, Equity snapshot |
| `get_income_statement` | `from_date`, `to_date` | Income vs Expenses for period |
| `get_account_ledger` | `account_id`, `from_date?`, `to_date?` | All entries for an account |
| `get_net_worth` | - | Total assets minus liabilities |
| `get_expense_summary` | `from_date`, `to_date`, `group_by?` | Expenses grouped by category/month |
| `get_monthly_trend` | `months?` | Income/expense trends |

#### Utility Tools

| Tool | Arguments | Description |
|------|-----------|-------------|
| `search_transactions` | `query`, `limit?` | Search by description |
| `get_account_suggestions` | `description` | Suggest accounts based on transaction description |
| `validate_transaction` | `entries[]` | Check if entries balance (debits = credits) |

### Resources (Read-Only Context)

Resources provide read-only data that AI can use for context.

| Resource | URI | Description |
|----------|-----|-------------|
| Account Types | `pm:///account-types` | List of account types with normal balances |
| Chart of Accounts | `pm:///accounts` | Full chart of accounts with balances |
| Account Details | `pm:///accounts/{id}` | Single account with balance |
| Recent Transactions | `pm:///transactions/recent` | Last 50 transactions |
| Dashboard Summary | `pm:///dashboard` | Net worth, monthly summary, recent activity |

### Prompts (Conversation Templates)

Pre-built prompts for common workflows.

| Prompt | Arguments | Description |
|--------|-----------|-------------|
| `record_from_statement` | `statement_text` | Parse bank/CC statement and create entries |
| `monthly_review` | `month`, `year` | Generate monthly financial review |
| `categorize_transaction` | `description`, `amount` | Suggest appropriate accounts for a transaction |

---

## Transaction Classification System

Automatically suggest appropriate accounts for transactions based on description, amount, and merchant.

### Overview

```
┌─────────────────────────────────────────────────────────────────┐
│                    Classification Flow                          │
├─────────────────────────────────────────────────────────────────┤
│                                                                 │
│  New Transaction ──▶ Classification ──▶ Suggested Account(s)   │
│  (description,        Prompt            with confidence         │
│   amount, merchant)   (prompts/)                                │
│                                                                 │
└─────────────────────────────────────────────────────────────────┘
```

### Components

#### 1. Classification Prompt

Location: `app/prompts/classification_prompt.md`

The prompt contains:
- List of available expense/income accounts with descriptions
- Classification rules and heuristics
- Example mappings (merchant → account)

**Simple Prompt:**
```markdown
# Transaction Classification Prompt

You are a personal finance assistant. Given a transaction description and amount,
suggest the most appropriate accounts for recording this transaction.

## Available Expense Accounts
- Groceries: Food and household supplies (BigBasket, Zepto, DMart, Swiggy Instamart)
- Dining Out: Restaurants, cafes, food delivery (Zomato, Swiggy, restaurants)
- Transportation: Fuel, Uber, Ola, metro, parking
- Utilities: Electricity, water, gas, internet, phone bills
- Shopping: Clothing, electronics, Amazon, Flipkart
- Entertainment: Movies, Netflix, Spotify, games
- Healthcare: Medicines, doctor visits, lab tests
- Personal Care: Salon, gym, grooming
...

## Rules
1. Look for merchant names in the description
2. Consider the amount (small amounts likely groceries/dining, large amounts likely shopping/bills)
3. If unsure, suggest top 3 possibilities with confidence scores

## Output Format
{
  "suggested_account": "Groceries",
  "confidence": 0.85,
  "alternatives": [
    {"account": "Dining Out", "confidence": 0.10},
    {"account": "Shopping", "confidence": 0.05}
  ],
  "reasoning": "Description contains 'BigBasket' which is a grocery delivery service"
}
```

#### 2. Classification Service

Uses **Claude Code CLI** to run the classification prompt. If CLI is not available, returns an error.

```ruby
# app/services/classification_service.rb
class ClassificationService
  PROMPT_PATH = Rails.root.join('app/prompts/classification_prompt.md')

  class ClaudeCodeNotAvailable < StandardError; end

  def self.classify(description:, amount:, merchant: nil)
    ensure_claude_code_available!

    prompt = build_full_prompt(description, amount, merchant)
    result = run_claude_code(prompt)

    parse_classification_response(result)
  end

  def self.claude_code_available?
    system('which claude > /dev/null 2>&1')
  end

  private

  def self.ensure_claude_code_available!
    unless claude_code_available?
      raise ClaudeCodeNotAvailable, "Claude Code CLI is not available. Please install it to use classification."
    end
  end

  def self.run_claude_code(prompt)
    # Run claude CLI with the prompt
    # Using --print flag for non-interactive output
    result = `echo #{Shellwords.escape(prompt)} | claude --print 2>&1`

    unless $?.success?
      raise ClaudeCodeNotAvailable, "Failed to run Claude Code CLI: #{result}"
    end

    result
  end

  def self.build_full_prompt(description, amount, merchant)
    base_prompt = load_prompt
    available_accounts = Account.active.includes(:account_type).map do |a|
      "- #{a.name} (#{a.account_type.name}): #{a.description}"
    end.join("\n")

    <<~PROMPT
      #{base_prompt}

      ## Available Accounts
      #{available_accounts}

      ## Transaction to Classify
      - Description: #{description}
      - Amount: ₹#{amount / 100.0}
      #{"- Merchant: #{merchant}" if merchant.present?}

      Respond with JSON only.
    PROMPT
  end

  def self.load_prompt
    File.read(PROMPT_PATH)
  end

  def self.parse_classification_response(result)
    # Extract JSON from response
    json_match = result.match(/\{.*\}/m)
    return { error: "Could not parse classification response" } unless json_match

    JSON.parse(json_match[0], symbolize_names: true)
  rescue JSON::ParserError
    { error: "Invalid JSON in classification response" }
  end
end
```

#### 3. Error Handling

When Claude Code CLI is not available:

**MCP Tool Response:**
```json
{
  "success": false,
  "error": "Claude Code CLI is not available. Please install it to use classification.",
  "install_instructions": "Visit https://claude.ai/code to install Claude Code CLI"
}
```

**Web UI:**
- Show alert/banner: "Classification unavailable - Claude Code CLI not installed"
- Disable "Auto-classify" buttons
- Allow manual account selection only

### MCP Tools for Classification

| Tool | Arguments | Description |
|------|-----------|-------------|
| `classify_transaction` | `description`, `amount`, `merchant?` | Get account suggestions for a transaction |
| `bulk_classify` | `transactions[]` | Classify multiple transactions at once |

### Workflow Example

**User**: "I have a transaction: 'SWIGGY ORDER 12345' for ₹450"

**AI calls**: `classify_transaction`
```json
{
  "description": "SWIGGY ORDER 12345",
  "amount": 45000
}
```

**Response**:
```json
{
  "suggested_account": "Dining Out",
  "confidence": 0.92,
  "alternatives": [
    {"account": "Groceries", "confidence": 0.08}
  ],
  "reasoning": "Swiggy is primarily a food delivery service. Amount (₹450) typical for meal delivery."
}
```

### Prompt Storage

```
app/
└── prompts/
    └── classification_prompt.md      # Prompt used for classification
```

---

## Data Model

### Account Types (Chart of Accounts)

#### 1. Asset Accounts
Track what you own or are owed.

| Account | Description |
|---------|-------------|
| Cash | Physical cash on hand |
| Bank Accounts | Checking, savings accounts |
| Investments | Stocks, bonds, mutual funds, retirement accounts |
| Petty Cash | Small cash reserves |
| Prepaid Expenses | Subscriptions, insurance paid in advance |
| Receivables | Money owed to you by others |
| Fixed Assets | Property, vehicles, valuable items |

#### 2. Liability Accounts
Track what you owe to others.

| Account | Description |
|---------|-------------|
| Credit Cards | Credit card balances |
| Loans | Personal loans, car loans |
| Mortgages | Home loans |
| Tax Payable | Taxes owed |
| Other Payables | Money you owe to others |

#### 3. Income Accounts
Track money coming in.

| Account | Description |
|---------|-------------|
| Salary | Employment income |
| Freelance Income | Contract/gig work |
| Investment Income | Dividends, interest, capital gains |
| Rental Income | Property rental earnings |
| Gifts Received | Monetary gifts |
| Other Income | Miscellaneous income |

#### 4. Expense Accounts
Track money going out.

| Account | Description |
|---------|-------------|
| Housing | Rent, mortgage payments, repairs |
| Utilities | Electricity, water, gas, internet |
| Groceries | Food and household supplies |
| Transportation | Fuel, public transit, car maintenance |
| Healthcare | Medical, dental, prescriptions |
| Insurance | Health, auto, home, life insurance |
| Dining Out | Restaurants, takeout |
| Entertainment | Movies, streaming, hobbies |
| Shopping | Clothing, electronics, personal items |
| Travel | Vacations, trips |
| Education | Courses, books, tuition |
| Personal Care | Haircuts, gym, wellness |
| Subscriptions | Monthly services |
| Bank Fees | Account fees, ATM charges |
| Taxes | Income tax, property tax |
| Gifts Given | Presents, donations |
| Miscellaneous | Uncategorized expenses |

#### 5. Equity Accounts
Track net worth and adjustments.

| Account | Description |
|---------|-------------|
| Opening Balance Equity | Used when setting initial balances |
| Retained Earnings | Accumulated savings/net worth |

---

## Database Schema

```
account_types
  - id
  - name (Asset, Liability, Income, Expense, Equity)
  - normal_balance (debit/credit)
  - classification (for reporting: current_asset, fixed_asset, etc.)

accounts
  - id
  - account_type_id (foreign key)
  - name
  - description
  - currency (default: INR)
  - is_active (default: true)
  - created_at
  - updated_at

transactions
  - id
  - date
  - description
  - notes (text, optional) - detailed notes about the transaction
  - metadata (JSON, optional) - structured data (tags, merchant, receipt_url, etc.)
  - reference_number (optional)
  - created_at
  - updated_at

transaction_entries
  - id
  - transaction_id (foreign key)
  - account_id (foreign key)
  - amount (integer, in paise)
  - entry_type (debit/credit)
  - created_at
  - updated_at
```

---

## Technical Requirements

### Dependencies

```ruby
# Gemfile
gem 'rails', '~> 8.0'
gem 'sqlite3'
gem 'fast-mcp'  # MCP server implementation
```

### MCP Server Setup

```ruby
# config/initializers/fast_mcp.rb
FastMcp.mount_in_rails(
  Rails.application,
  name: 'personal-money-manager',
  version: '1.0.0',
  path_prefix: '/mcp',
  describe_tools_to_llms: true
) do |server|
  Rails.application.config.after_initialize do
    # Register all tools
    server.register_tools(*ApplicationTool.descendants)

    # Register all resources
    server.register_resources(*ApplicationResource.descendants)

    # Register prompts
    server.register_prompts(*ApplicationPrompt.descendants)
  end
end
```

### Directory Structure

```
app/
├── models/
│   ├── account.rb
│   ├── account_type.rb
│   ├── transaction.rb
│   └── transaction_entry.rb
├── services/                       # Shared Business Logic
│   ├── account_service.rb
│   ├── transaction_service.rb
│   └── report_service.rb
├── tools/                          # MCP Tools
│   ├── application_tool.rb
│   ├── accounts/
│   │   ├── list_accounts_tool.rb
│   │   ├── create_account_tool.rb
│   │   └── ...
│   ├── transactions/
│   │   ├── record_expense_tool.rb
│   │   ├── record_income_tool.rb
│   │   └── ...
│   └── reports/
│       ├── get_balance_sheet_tool.rb
│       └── ...
├── resources/                      # MCP Resources
│   ├── application_resource.rb
│   ├── chart_of_accounts_resource.rb
│   ├── dashboard_resource.rb
│   └── ...
├── prompts/                        # MCP Prompts
│   ├── application_prompt.rb
│   ├── record_from_statement_prompt.rb
│   └── ...
├── controllers/                    # Web UI Controllers
│   ├── application_controller.rb
│   ├── dashboard_controller.rb
│   ├── accounts_controller.rb
│   ├── transactions_controller.rb
│   └── reports_controller.rb
├── views/                          # Web UI Views
│   ├── layouts/
│   │   └── application.html.erb
│   ├── dashboard/
│   │   └── index.html.erb
│   ├── accounts/
│   │   ├── index.html.erb
│   │   ├── show.html.erb
│   │   ├── new.html.erb
│   │   └── edit.html.erb
│   ├── transactions/
│   │   ├── index.html.erb
│   │   ├── show.html.erb
│   │   ├── new_expense.html.erb
│   │   ├── new_income.html.erb
│   │   ├── new_transfer.html.erb
│   │   └── new_journal.html.erb
│   └── reports/
│       ├── balance_sheet.html.erb
│       ├── income_statement.html.erb
│       └── expense_summary.html.erb
└── javascript/                     # Hotwire/Stimulus
    └── controllers/
        ├── transaction_form_controller.js
        └── account_picker_controller.js
```

### Business Rules

1. **Balance Integrity**: Total debits must equal total credits for every transaction
2. **Account Balance Calculation**:
   - Assets/Expenses: Balance = Debits - Credits
   - Liabilities/Income/Equity: Balance = Credits - Debits
3. **Soft Deletes**: Accounts with transactions cannot be hard deleted
4. **Currency**: All amounts stored in smallest unit (paise)
5. **Opening Balances**: Created as transactions against Opening Balance Equity account

---

## Data Integrity & Validation

Double-entry bookkeeping requires strict validation at every layer to ensure books always balance.

### Core Invariant

> **For every transaction: Sum of Debits = Sum of Credits**

This is enforced at multiple layers for defense in depth.

### Layer 1: Database Constraints

```sql
-- transaction_entries table
CREATE TABLE transaction_entries (
  id INTEGER PRIMARY KEY,
  transaction_id INTEGER NOT NULL REFERENCES transactions(id) ON DELETE CASCADE,
  account_id INTEGER NOT NULL REFERENCES accounts(id),
  amount INTEGER NOT NULL CHECK (amount > 0),  -- Must be positive
  entry_type VARCHAR(6) NOT NULL CHECK (entry_type IN ('debit', 'credit')),
  created_at DATETIME NOT NULL,
  updated_at DATETIME NOT NULL
);

-- Ensure at least 2 entries per transaction (enforced via trigger or application)
-- Ensure debits = credits (enforced via trigger or application)
```

**Database Trigger** (SQLite):
```sql
CREATE TRIGGER validate_transaction_balance
AFTER INSERT ON transaction_entries
BEGIN
  SELECT CASE
    WHEN (
      SELECT SUM(CASE WHEN entry_type = 'debit' THEN amount ELSE 0 END) -
             SUM(CASE WHEN entry_type = 'credit' THEN amount ELSE 0 END)
      FROM transaction_entries
      WHERE transaction_id = NEW.transaction_id
    ) != 0
    AND (
      SELECT COUNT(*) FROM transaction_entries WHERE transaction_id = NEW.transaction_id
    ) >= 2
    THEN RAISE(ABORT, 'Transaction entries must balance: total debits must equal total credits')
  END;
END;
```

### Layer 2: Model Validations (ActiveRecord)

```ruby
# app/models/transaction.rb
class Transaction < ApplicationRecord
  has_many :entries, class_name: 'TransactionEntry', dependent: :destroy

  validates :date, presence: true
  validates :description, presence: true
  validate :entries_must_balance
  validate :must_have_at_least_two_entries

  private

  def entries_must_balance
    return if entries.empty?

    total_debits = entries.select { |e| e.debit? }.sum(&:amount)
    total_credits = entries.select { |e| e.credit? }.sum(&:amount)

    unless total_debits == total_credits
      errors.add(:base, "Transaction does not balance. Debits: #{total_debits}, Credits: #{total_credits}")
    end
  end

  def must_have_at_least_two_entries
    if entries.size < 2
      errors.add(:base, "Transaction must have at least 2 entries")
    end
  end
end

# app/models/transaction_entry.rb
class TransactionEntry < ApplicationRecord
  belongs_to :transaction
  belongs_to :account

  validates :amount, presence: true, numericality: { greater_than: 0 }
  validates :entry_type, presence: true, inclusion: { in: %w[debit credit] }

  def debit?
    entry_type == 'debit'
  end

  def credit?
    entry_type == 'credit'
  end
end
```

### Layer 3: Service Layer Validation

All transaction creation goes through the service layer, which validates before saving:

```ruby
# app/services/transaction_service.rb
class TransactionService
  class ValidationError < StandardError; end
  class BalanceError < ValidationError; end

  def self.create_transaction(date:, description:, entries:)
    # Validate balance BEFORE creating anything
    validate_entries_balance!(entries)

    ActiveRecord::Base.transaction do
      txn = Transaction.create!(date: date, description: description)

      entries.each do |entry|
        txn.entries.create!(
          account_id: entry[:account_id],
          amount: entry[:amount],
          entry_type: entry[:entry_type]
        )
      end

      # Double-check after creation
      unless txn.balanced?
        raise BalanceError, "Transaction failed balance check after creation"
      end

      txn
    end
  end

  def self.record_expense(date:, description:, amount:, expense_account_id:, payment_account_id:)
    create_transaction(
      date: date,
      description: description,
      entries: [
        { account_id: expense_account_id, amount: amount, entry_type: 'debit' },
        { account_id: payment_account_id, amount: amount, entry_type: 'credit' }
      ]
    )
  end

  def self.record_income(date:, description:, amount:, income_account_id:, deposit_account_id:)
    create_transaction(
      date: date,
      description: description,
      entries: [
        { account_id: deposit_account_id, amount: amount, entry_type: 'debit' },
        { account_id: income_account_id, amount: amount, entry_type: 'credit' }
      ]
    )
  end

  def self.record_transfer(date:, description:, amount:, from_account_id:, to_account_id:)
    create_transaction(
      date: date,
      description: description,
      entries: [
        { account_id: to_account_id, amount: amount, entry_type: 'debit' },
        { account_id: from_account_id, amount: amount, entry_type: 'credit' }
      ]
    )
  end

  private

  def self.validate_entries_balance!(entries)
    raise ValidationError, "Must have at least 2 entries" if entries.size < 2

    total_debits = entries.select { |e| e[:entry_type] == 'debit' }.sum { |e| e[:amount] }
    total_credits = entries.select { |e| e[:entry_type] == 'credit' }.sum { |e| e[:amount] }

    unless total_debits == total_credits
      raise BalanceError, "Entries do not balance. Debits: #{total_debits}, Credits: #{total_credits}"
    end

    entries.each do |entry|
      raise ValidationError, "Amount must be positive" if entry[:amount] <= 0
      raise ValidationError, "Invalid entry_type" unless %w[debit credit].include?(entry[:entry_type])
    end
  end
end
```

### Layer 4: MCP Tool Validation

MCP tools validate inputs and return clear errors to AI clients:

```ruby
# app/tools/transactions/record_expense_tool.rb
class RecordExpenseTool < ApplicationTool
  description "Record an expense transaction"

  arguments do
    required(:date).filled(:date).description("Transaction date (YYYY-MM-DD)")
    required(:description).filled(:string).description("What was this expense for?")
    required(:amount).filled(:integer, gt?: 0).description("Amount in paise (must be positive)")
    required(:expense_account_id).filled(:integer).description("Expense category account ID")
    required(:payment_account_id).filled(:integer).description("Bank/Credit Card account ID")
  end

  def call(date:, description:, amount:, expense_account_id:, payment_account_id:)
    # Validate accounts exist and are correct types
    expense_account = Account.find_by(id: expense_account_id)
    payment_account = Account.find_by(id: payment_account_id)

    return error_response("Expense account not found") unless expense_account
    return error_response("Payment account not found") unless payment_account
    return error_response("expense_account_id must be an Expense account") unless expense_account.expense?
    return error_response("payment_account_id must be an Asset or Liability account") unless payment_account.asset? || payment_account.liability?

    transaction = TransactionService.record_expense(
      date: date,
      description: description,
      amount: amount,
      expense_account_id: expense_account_id,
      payment_account_id: payment_account_id
    )

    {
      success: true,
      transaction_id: transaction.id,
      message: "Recorded expense of #{format_amount(amount)} for '#{description}'"
    }
  rescue TransactionService::BalanceError => e
    error_response("Balance error: #{e.message}")
  rescue TransactionService::ValidationError => e
    error_response("Validation error: #{e.message}")
  rescue ActiveRecord::RecordInvalid => e
    error_response("Invalid record: #{e.message}")
  end

  private

  def error_response(message)
    { success: false, error: message }
  end

  def format_amount(paise)
    "₹#{paise / 100.0}"
  end
end

# app/tools/transactions/create_transaction_tool.rb (Advanced - manual entries)
class CreateTransactionTool < ApplicationTool
  description "Create a transaction with custom debit/credit entries. Entries MUST balance."

  arguments do
    required(:date).filled(:date).description("Transaction date")
    required(:description).filled(:string).description("Transaction description")
    required(:entries).array(:hash) do
      required(:account_id).filled(:integer)
      required(:amount).filled(:integer, gt?: 0)
      required(:entry_type).filled(:string, included_in?: %w[debit credit])
    end.description("Array of entries. Sum of debits must equal sum of credits.")
  end

  def call(date:, description:, entries:)
    # Pre-validate balance before attempting creation
    total_debits = entries.select { |e| e[:entry_type] == 'debit' }.sum { |e| e[:amount] }
    total_credits = entries.select { |e| e[:entry_type] == 'credit' }.sum { |e| e[:amount] }

    unless total_debits == total_credits
      return {
        success: false,
        error: "Entries do not balance",
        total_debits: total_debits,
        total_credits: total_credits,
        difference: (total_debits - total_credits).abs
      }
    end

    transaction = TransactionService.create_transaction(
      date: date,
      description: description,
      entries: entries
    )

    { success: true, transaction_id: transaction.id }
  rescue TransactionService::ValidationError => e
    { success: false, error: e.message }
  end
end
```

### Layer 5: Web UI Validation

Client-side validation for immediate feedback, plus server-side validation:

```javascript
// app/javascript/controllers/transaction_form_controller.js
import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["debitTotal", "creditTotal", "balanceStatus", "submitButton", "entry"]

  connect() {
    this.validateBalance()
  }

  validateBalance() {
    let totalDebits = 0
    let totalCredits = 0

    this.entryTargets.forEach(entry => {
      const amount = parseInt(entry.querySelector('[data-amount]').value) || 0
      const type = entry.querySelector('[data-entry-type]').value

      if (type === 'debit') totalDebits += amount
      if (type === 'credit') totalCredits += amount
    })

    this.debitTotalTarget.textContent = this.formatCurrency(totalDebits)
    this.creditTotalTarget.textContent = this.formatCurrency(totalCredits)

    const balanced = totalDebits === totalCredits && totalDebits > 0

    if (balanced) {
      this.balanceStatusTarget.textContent = "✓ Balanced"
      this.balanceStatusTarget.className = "text-green-600"
      this.submitButtonTarget.disabled = false
    } else {
      const diff = Math.abs(totalDebits - totalCredits)
      this.balanceStatusTarget.textContent = `✗ Unbalanced by ${this.formatCurrency(diff)}`
      this.balanceStatusTarget.className = "text-red-600"
      this.submitButtonTarget.disabled = true
    }
  }

  formatCurrency(paise) {
    return `₹${(paise / 100).toFixed(2)}`
  }
}
```

### Validation Summary

| Layer | What it Validates | When |
|-------|-------------------|------|
| Database | Positive amounts, valid entry types, referential integrity | On every insert/update |
| Database Trigger | Debits = Credits for completed transactions | After inserts |
| Model | Balance check, minimum 2 entries, required fields | Before save |
| Service | Pre-validates before DB transaction, account types | Before creation |
| MCP Tool | Input types, account existence, account type correctness | Before calling service |
| Web UI (JS) | Real-time balance feedback, prevents unbalanced submission | On form input |
| Web UI (Server) | Same as Service layer | On form submission |

### Error Messages for AI Clients

When an MCP tool fails validation, it returns structured errors that help the AI self-correct:

```json
{
  "success": false,
  "error": "Entries do not balance",
  "total_debits": 50000,
  "total_credits": 45000,
  "difference": 5000,
  "hint": "Add a credit entry for ₹50.00 or reduce debit entries"
}
```

```json
{
  "success": false,
  "error": "expense_account_id must be an Expense account",
  "provided_account": { "id": 1, "name": "HDFC Savings", "type": "Asset" },
  "hint": "Use an Expense account like 'Groceries' (id: 4) or 'Dining Out' (id: 5)"
}
```

### Audit & Reconciliation

For ongoing integrity checks:

```ruby
# app/services/audit_service.rb
class AuditService
  # Check all transactions balance
  def self.verify_all_transactions
    unbalanced = []

    Transaction.find_each do |txn|
      unless txn.balanced?
        unbalanced << {
          id: txn.id,
          date: txn.date,
          description: txn.description,
          debits: txn.total_debits,
          credits: txn.total_credits
        }
      end
    end

    unbalanced
  end

  # Verify accounting equation: Assets = Liabilities + Equity
  def self.verify_accounting_equation
    assets = Account.assets.sum(&:balance)
    liabilities = Account.liabilities.sum(&:balance)
    equity = Account.equity.sum(&:balance)
    income = Account.income.sum(&:balance)
    expenses = Account.expenses.sum(&:balance)

    # Assets = Liabilities + Equity + (Income - Expenses)
    left_side = assets
    right_side = liabilities + equity + income - expenses

    {
      balanced: left_side == right_side,
      assets: assets,
      liabilities: liabilities,
      equity: equity,
      income: income,
      expenses: expenses,
      difference: left_side - right_side
    }
  end
end
```

### Connecting AI Clients

**MCP Server URL**: `http://localhost:3000/mcp`

**Claude Desktop Configuration** (`claude_desktop_config.json`):
```json
{
  "mcpServers": {
    "personal-money-manager": {
      "url": "http://localhost:3000/mcp",
      "transport": "sse"
    }
  }
}
```

---

## Web UI (Full-Featured)

Complete web interface for visual management of all entities. While MCP is the primary interface for AI-driven workflows, the web UI provides full CRUD capabilities for users who prefer visual interaction.

### Pages

#### Dashboard
- Net worth summary with trend chart
- Monthly income vs expenses chart
- Recent transactions list
- Account balances overview (grouped by type)
- Quick action buttons (record expense, income, transfer)

#### Accounts

| Page | Features |
|------|----------|
| Account List | View all accounts grouped by type, search/filter, balance summary |
| Account Detail | Account info, current balance, ledger view |
| Create Account | Form to create new account with type, name, description, opening balance |
| Edit Account | Update account details, deactivate account |

#### Transactions

| Page | Features |
|------|----------|
| Transaction List | Paginated list with filters (date range, account, type), search |
| Transaction Detail | View transaction with all debit/credit entries |
| Record Expense | Simplified form: date, description, amount, expense category, payment account |
| Record Income | Simplified form: date, description, amount, income source, deposit account |
| Record Transfer | Simplified form: date, description, amount, from account, to account |
| Journal Entry | Advanced form for multi-entry transactions |
| Edit Transaction | Modify transaction details and entries |

#### Reports

| Report | Features |
|--------|----------|
| Balance Sheet | Assets, Liabilities, Equity as of a date; printable |
| Income Statement | Income vs Expenses for a period; printable |
| Cash Flow | Money in/out summary for a period |
| Expense by Category | Pie/bar chart breakdown; drill-down to transactions |
| Monthly Trends | Line chart showing income/expense over months |
| Account Ledger | Full transaction history for any account; exportable |

#### Settings

| Page | Features |
|------|----------|
| Chart of Accounts | Manage account types and default accounts |
| Preferences | Default currency, date format, theme |
| Data Management | Export data (CSV/JSON), backup database |

### UI Components

| Component | Description |
|-----------|-------------|
| Account Picker | Dropdown with type-ahead search, grouped by account type |
| Date Picker | Calendar input with quick options (today, yesterday, last week) |
| Amount Input | Formatted currency input (₹), stores in paise |
| Transaction Form | Dynamic debit/credit entry rows that must balance |
| Balance Display | Color-coded (green positive, red negative), formatted |

### Design Principles
- Clean, minimal interface
- Mobile-responsive (works on phone for quick entries)
- Fast page loads (Turbo/Hotwire for SPA-like experience)
- Keyboard shortcuts for power users
- Print-friendly report layouts

---

## Example Interactions

### Recording an Expense
**User**: "I spent ₹850 on groceries at BigBasket today from my HDFC account"

**AI calls**: `record_expense` tool
```json
{
  "date": "2026-01-24",
  "description": "BigBasket groceries",
  "amount": 85000,
  "expense_account_id": 4,
  "payment_account_id": 1
}
```

### Processing a Bank Statement
**User**: "Here's my HDFC statement for January" (pastes text or uploads PDF)

**AI calls**: `record_from_statement` prompt, then multiple `record_expense`/`record_income` tools

### Checking Finances
**User**: "How much did I spend on dining out this month?"

**AI calls**: `get_expense_summary` tool
```json
{
  "from_date": "2026-01-01",
  "to_date": "2026-01-31",
  "group_by": "account"
}
```

### Monthly Review
**User**: "Give me a summary of my finances for December"

**AI calls**: `get_income_statement`, `get_balance_sheet`, `get_expense_summary` tools

---

## MVP Scope

### Phase 1 - Foundation & Core MCP
1. Database schema and models
2. Service layer (AccountService, TransactionService, ReportService)
3. **MCP server setup with fast-mcp**
4. **Core MCP tools**: list_accounts, create_account, record_expense, record_income, record_transfer
5. **Core MCP resources**: chart_of_accounts, dashboard
6. Seed data with default account types and common accounts

### Phase 2 - Complete MCP Coverage
1. All account management tools
2. All transaction tools
3. All reporting tools
4. MCP prompts for statement processing
5. Search and suggestion tools

### Phase 3 - Web UI (Core)
1. Dashboard with net worth and monthly summary
2. Account management (list, create, edit, view ledger)
3. Transaction management (list, record expense/income/transfer)
4. Basic styling with Tailwind CSS

### Phase 4 - Web UI (Reports & Polish)
1. Balance sheet report
2. Income statement report
3. Expense breakdown charts
4. Monthly trends visualization
5. Print-friendly report layouts
6. Mobile-responsive design

### Phase 5 - Advanced Features
1. Recurring transactions
2. Data export (CSV/JSON)
3. Database backup/restore
4. Multi-currency support
5. Receipt attachments

---

## Summary

This Personal Money Manager is built **MCP-first** with a **full-featured Web UI**:

**MCP Interface (Primary)**
- AI assistants connect via MCP protocol
- Natural language: "Record ₹500 for dinner at Swiggy from my SBI card"
- Statement processing: Paste bank statements, AI creates entries
- Queries: "What's my net worth?" / "How much did I spend last month?"

**Web UI (Full CRUD)**
- Visual management of accounts and transactions
- Dashboard with charts and trends
- Printable financial reports
- Mobile-responsive for quick entries on the go

**Core Principles**
- **Privacy**: Runs locally, your data never leaves your machine
- **Accuracy**: Double-entry bookkeeping ensures balanced books
- **Flexibility**: Use AI, web UI, or both - same underlying data
