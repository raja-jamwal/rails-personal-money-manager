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
| `create_transaction` | `date`, `description`, `entries[]` | Create transaction with multiple entries |
| `record_expense` | `date`, `description`, `amount`, `expense_account_id`, `payment_account_id` | Simplified: record an expense |
| `record_income` | `date`, `description`, `amount`, `income_account_id`, `deposit_account_id` | Simplified: record income |
| `record_transfer` | `date`, `description`, `amount`, `from_account_id`, `to_account_id` | Simplified: transfer between accounts |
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
