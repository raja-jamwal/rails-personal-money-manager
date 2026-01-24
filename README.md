# Personal Money Manager

A personal finance management application built with Ruby on Rails, designed as an **MCP-first** application. The primary interface is through Model Context Protocol (MCP), allowing AI assistants to manage your finances through natural language. A full-featured web UI provides visual dashboards, reports, and complete CRUD capabilities.

![Dashboard](docs/screenshots/01-dashboard.png)

## Table of Contents

- [Features](#features)
- [Screenshots](#screenshots)
- [Architecture](#architecture)
- [Installation](#installation)
- [Usage](#usage)
  - [Web Interface](#web-interface)
  - [MCP Interface](#mcp-interface)
- [MCP Tools Reference](#mcp-tools-reference)
- [MCP Resources Reference](#mcp-resources-reference)
- [MCP Prompts Reference](#mcp-prompts-reference)
- [Data Model](#data-model)
- [Account Types](#account-types)
- [Double-Entry Bookkeeping](#double-entry-bookkeeping)
- [Development](#development)
- [Testing](#testing)
- [License](#license)

---

## Features

### Core Features

- **Double-Entry Bookkeeping**: Every transaction affects at least two accounts (debit and credit), ensuring your books always balance
- **MCP-First Architecture**: Primary interface through Model Context Protocol for AI-driven financial management
- **Full Web UI**: Complete CRUD operations through a modern, responsive web interface
- **Local-First Design**: Single-user application running locally with SQLite - your data stays on your machine
- **Interactive Charts**: Visual representation of income vs expenses trends and expense breakdowns
- **Comprehensive Reports**: Balance Sheet, Income Statement, Trial Balance, and Account Summary reports

### MCP Capabilities

- Natural language financial management through AI assistants
- 15+ MCP tools for account and transaction management
- Real-time resources for dashboard and account data
- Prompts for statement processing and transaction classification

### Web UI Features

- **Dashboard**: Net worth overview, monthly income/expenses, trend charts, expense breakdown, recent transactions
- **Accounts**: Full account management with balance tracking, organized by type
- **Transactions**: Transaction list with filtering, double-entry journal entries
- **Reports**: Balance Sheet, Income Statement, Trial Balance, Account Summary

---

## Screenshots

### Dashboard
The main dashboard provides a comprehensive financial overview with net worth, monthly statistics, and interactive charts.

![Dashboard Top](docs/screenshots/01-dashboard.png)
*Dashboard showing net worth, income/expenses, and charts*

![Dashboard Bottom](docs/screenshots/02-dashboard-bottom.png)
*Recent transactions and quick actions*

### Accounts
Manage all your financial accounts organized by type (Assets, Liabilities, Income, Expenses, Equity).

![Accounts](docs/screenshots/03-accounts.png)
*Account list with balances organized by type*

### Transactions
View and manage all transactions with filtering capabilities and double-entry bookkeeping.

![Transactions](docs/screenshots/04-transactions.png)
*Transaction list with account tags and filters*

### New Transaction
Create transactions with proper double-entry bookkeeping - debits must equal credits.

![New Transaction](docs/screenshots/05-new-transaction.png)
*Transaction form with journal entries*

### Reports
Generate financial reports including Balance Sheet, Income Statement, Trial Balance, and Account Summary.

![Reports](docs/screenshots/06-reports.png)
*Report selection page*

### Balance Sheet
View your current financial position with assets, liabilities, equity, and net worth.

![Balance Sheet](docs/screenshots/07-balance-sheet.png)
*Balance Sheet report*

### Income Statement
Analyze income and expenses for any period to understand profitability.

![Income Statement](docs/screenshots/08-income-statement.png)
*Income Statement with date range selection*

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
│  │     Account, Txn, TransactionEntry, AccountType       │  │
│  └───────────────────────────┬───────────────────────────┘  │
│                              ▼                              │
│  ┌───────────────────────────────────────────────────────┐  │
│  │                   SQLite Database                     │  │
│  └───────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────┘
```

### Directory Structure

```
app/
├── models/                    # ActiveRecord models
│   ├── account.rb
│   ├── account_type.rb
│   ├── txn.rb                 # Transaction model
│   └── transaction_entry.rb
├── services/                  # Business logic layer
│   ├── account_service.rb
│   ├── transaction_service.rb
│   ├── report_service.rb
│   └── classification_service.rb
├── tools/                     # MCP Tools
│   ├── application_tool.rb
│   ├── accounts/
│   ├── transactions/
│   ├── reports/
│   └── classification/
├── resources/                 # MCP Resources
│   ├── application_resource.rb
│   ├── account_types_resource.rb
│   ├── chart_of_accounts_resource.rb
│   ├── dashboard_resource.rb
│   └── recent_transactions_resource.rb
├── prompts/                   # MCP Prompts
│   ├── application_prompt.rb
│   ├── monthly_review_prompt.rb
│   └── record_from_statement_prompt.rb
├── controllers/               # Web UI controllers
├── views/                     # Web UI views
└── javascript/                # Stimulus controllers
```

---

## Installation

### Prerequisites

- Ruby 3.2+
- Rails 8.0+
- Node.js 18+ (for asset compilation)
- SQLite3

### Setup

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd rails-personal-money-manager
   ```

2. **Install dependencies**
   ```bash
   bundle install
   ```

3. **Setup the database**
   ```bash
   bin/rails db:setup
   ```
   This will create the database, run migrations, and seed default account types and accounts.

4. **Load sample data (optional)**
   ```bash
   bin/rails runner db/seeds/sample_transactions.rb
   ```
   This creates ~110 sample transactions for demo purposes.

5. **Start the server**
   ```bash
   bin/rails server
   ```

6. **Access the application**
   - Web UI: http://localhost:3000
   - MCP endpoint: http://localhost:3000/mcp

---

## Usage

### Web Interface

Navigate to http://localhost:3000 to access the web interface.

#### Dashboard
- View your net worth and monthly income/expenses
- See income vs expenses trend chart (6 months)
- View expense breakdown by category
- See recent transactions
- Quick actions for common tasks

#### Accounts
- View all accounts organized by type
- Create new accounts
- Edit account details
- View account balance and transaction history
- Deactivate accounts (soft delete)

#### Transactions
- View all transactions with pagination
- Filter by date range and account
- Create new transactions with journal entries
- Edit and delete transactions
- View transaction details with all entries

#### Reports
- **Balance Sheet**: Assets, Liabilities, Equity, and Net Worth
- **Income Statement**: Income vs Expenses for a period
- **Trial Balance**: Verify books are balanced
- **Account Summary**: Transaction history for specific accounts

### MCP Interface

Connect your AI client to the MCP server at `http://localhost:3000/mcp`.

#### Claude Desktop Configuration

Add to your `claude_desktop_config.json`:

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

#### Example Interactions

**Recording an expense:**
> "I spent ₹850 on groceries at BigBasket today from my Cash account"

**Processing a bank statement:**
> "Here's my bank statement for January" (paste text)

**Checking finances:**
> "How much did I spend on dining out this month?"

**Monthly review:**
> "Give me a summary of my finances for December"

---

## MCP Tools Reference

### Account Management Tools

| Tool | Arguments | Description |
|------|-----------|-------------|
| `list_accounts` | `type?` (Asset/Liability/Income/Expense/Equity) | List all accounts, optionally filtered by type |
| `get_account` | `id` | Get account details with current balance |
| `create_account` | `name`, `account_type_id`, `description?` | Create a new account |
| `update_account` | `id`, `name?`, `description?`, `is_active?` | Update account details |
| `deactivate_account` | `id` | Soft-delete an account |

### Transaction Tools

| Tool | Arguments | Description |
|------|-----------|-------------|
| `list_transactions` | `from_date?`, `to_date?`, `account_id?`, `limit?` | List transactions with filters |
| `get_transaction` | `id` | Get transaction with all entries |
| `create_transaction` | `date`, `description`, `entries[]`, `notes?` | Create transaction with multiple entries |
| `record_expense` | `date`, `description`, `amount`, `expense_account_id`, `payment_account_id`, `notes?` | Simplified: record an expense |
| `record_income` | `date`, `description`, `amount`, `income_account_id`, `deposit_account_id`, `notes?` | Simplified: record income |
| `record_transfer` | `date`, `description`, `amount`, `from_account_id`, `to_account_id`, `notes?` | Simplified: transfer between accounts |
| `update_transaction` | `id`, `date?`, `description?`, `notes?` | Update transaction details |
| `delete_transaction` | `id` | Delete a transaction and its entries |

### Reporting Tools

| Tool | Arguments | Description |
|------|-----------|-------------|
| `get_balance_sheet` | `as_of_date?` | Assets, Liabilities, Equity snapshot |
| `get_income_statement` | `from_date`, `to_date` | Income vs Expenses for period |
| `get_trial_balance` | `as_of_date?` | All account balances with debits/credits |
| `get_account_ledger` | `account_id`, `from_date?`, `to_date?` | All entries for an account |

### Classification Tools

| Tool | Arguments | Description |
|------|-----------|-------------|
| `classify_transaction` | `description`, `amount`, `merchant?` | Get account suggestions for a transaction |
| `bulk_classify` | `transactions[]` | Classify multiple transactions at once |

---

## MCP Resources Reference

Resources provide read-only data that AI can use for context.

| Resource | URI | Description |
|----------|-----|-------------|
| Account Types | `pm:///account-types` | List of account types with normal balances |
| Chart of Accounts | `pm:///accounts` | Full chart of accounts with balances |
| Recent Transactions | `pm:///transactions/recent` | Last 50 transactions |
| Dashboard Summary | `pm:///dashboard` | Net worth, monthly summary, recent activity |

---

## MCP Prompts Reference

Pre-built prompts for common workflows.

| Prompt | Arguments | Description |
|--------|-----------|-------------|
| `record_from_statement` | `statement_text` | Parse bank/CC statement and create entries |
| `monthly_review` | `month`, `year` | Generate monthly financial review |

---

## Data Model

### Database Schema

```
account_types
  - id
  - name (Asset, Liability, Income, Expense, Equity)
  - normal_balance (debit/credit)
  - created_at, updated_at

accounts
  - id
  - account_type_id (foreign key)
  - name
  - description
  - currency (default: INR)
  - is_active (default: true)
  - created_at, updated_at

txns (transactions)
  - id
  - date
  - description
  - notes (text, optional)
  - reference_number (optional)
  - created_at, updated_at

transaction_entries
  - id
  - txn_id (foreign key)
  - account_id (foreign key)
  - amount (integer, in paise - smallest currency unit)
  - entry_type (debit/credit)
  - created_at, updated_at
```

---

## Account Types

### Asset Accounts
Track what you own or are owed.

| Account | Description |
|---------|-------------|
| Cash | Physical cash on hand |
| Petty Cash | Small cash reserves for minor expenses |
| Investments | Stocks, bonds, mutual funds, retirement accounts |
| Receivables | Money owed to you by others |
| Fixed Assets | Property, vehicles, valuable items |

### Liability Accounts
Track what you owe to others.

| Account | Description |
|---------|-------------|
| Tax Payable | Taxes owed |
| Other Payables | Money you owe to others |

### Income Accounts
Track money coming in.

| Account | Description |
|---------|-------------|
| Salary | Employment income |
| Freelance Income | Contract/gig work |
| Investment Income | Dividends, interest, capital gains |
| Rental Income | Property rental earnings |
| Gifts Received | Monetary gifts |
| Other Income | Miscellaneous income |

### Expense Accounts
Track money going out.

| Account | Description |
|---------|-------------|
| Housing | Rent, mortgage payments, repairs |
| Utilities | Electricity, water, gas, internet |
| Groceries | Food and household supplies |
| Transportation | Fuel, public transit, car maintenance |
| Healthcare | Medical, dental, prescriptions |
| Insurance | Health, auto, home, life insurance |
| Dining Out | Restaurants, takeout, food delivery |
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

### Equity Accounts
Track net worth and adjustments.

| Account | Description |
|---------|-------------|
| Opening Balance Equity | Used when setting initial balances |
| Retained Earnings | Accumulated savings/net worth |

---

## Double-Entry Bookkeeping

This application uses double-entry bookkeeping principles to ensure accuracy.

### Core Principle

> **For every transaction: Sum of Debits = Sum of Credits**

### How It Works

1. Every transaction must have at least 2 entries
2. Total debits must equal total credits
3. This is enforced at multiple layers:
   - Database constraints
   - Model validations
   - Service layer validation
   - UI validation (real-time)

### Account Balance Calculation

| Account Type | Normal Balance | Balance Formula |
|--------------|----------------|-----------------|
| Asset | Debit | Debits - Credits |
| Expense | Debit | Debits - Credits |
| Liability | Credit | Credits - Debits |
| Income | Credit | Credits - Debits |
| Equity | Credit | Credits - Debits |

### Example: Recording an Expense

When you spend ₹500 on groceries using cash:

| Account | Debit | Credit |
|---------|-------|--------|
| Groceries (Expense) | ₹500 | |
| Cash (Asset) | | ₹500 |

This increases your expense balance and decreases your cash balance.

### Example: Recording Income

When you receive ₹50,000 salary deposited to cash:

| Account | Debit | Credit |
|---------|-------|--------|
| Cash (Asset) | ₹50,000 | |
| Salary (Income) | | ₹50,000 |

This increases your cash balance and your income.

---

## Development

### Running the Development Server

```bash
bin/rails server
```

### Running the Console

```bash
bin/rails console
```

### Code Style

This project uses standard Ruby/Rails conventions. Run linting with:

```bash
bin/rubocop
```

---

## Testing

### Running Tests

```bash
bin/rails test
```

### Test Coverage

The test suite includes:
- Model tests (validations, associations, business logic)
- Service tests (AccountService, TransactionService, ReportService)
- Controller tests (all CRUD operations)
- Integration tests (MCP tools)

---

## Technology Stack

- **Backend**: Ruby on Rails 8.0
- **Database**: SQLite3
- **Frontend**: Hotwire (Turbo + Stimulus), Tailwind CSS
- **Charts**: Chart.js
- **MCP Server**: fast-mcp gem
- **Testing**: Minitest

---

## License

This project is open source and available under the MIT License.

---

## Contributing

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add some amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

---

## Acknowledgments

- Built with [Ruby on Rails](https://rubyonrails.org/)
- MCP integration via [fast-mcp](https://github.com/yjacquin/fast-mcp)
- Charts powered by [Chart.js](https://www.chartjs.org/)
- Styled with [Tailwind CSS](https://tailwindcss.com/)
