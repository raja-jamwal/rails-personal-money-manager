# Personal Money Manager - Requirements Document

## Overview

A personal finance management application built with Ruby on Rails. Unlike business-oriented accounting software, this application focuses on individual users tracking their personal income, expenses, assets, and liabilities.

## Core Concepts

### User-Centric Design
- All financial data is scoped to individual users
- Each user has their own complete set of accounts, transactions, and reports
- Multi-user support with complete data isolation

### Double-Entry Accounting (Simplified)
- Adopts double-entry bookkeeping principles for accuracy
- Every transaction affects at least two accounts (debit and credit)
- Ensures books always balance

---

## Data Model

### User
- Primary entity that owns all financial data
- Authentication (email/password)
- Profile settings (name, preferred currency, timezone)

### Account Types (Chart of Accounts)

Accounts are organized into the following categories, adapted for personal finance:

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
Track money going out. Personal finance categories:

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

## Features

### 1. Account Management

#### Create Accounts
- User can create accounts within any category
- Each account has:
  - Name
  - Account type (Asset, Liability, Income, Expense, Equity)
  - Currency (default to user's preferred currency)
  - Description (optional)
  - Active/Inactive status

#### Opening Balances
- Set initial balances when adding existing accounts
- Opening balance date
- Debit or Credit entry
- Opening Balance Adjustments account to maintain balance

#### Account Operations
- View all accounts grouped by type
- Edit account details
- Deactivate accounts (soft delete, preserves history)
- View account ledger (all transactions for an account)

### 2. Transaction Management

#### Record Transactions
- Date of transaction
- Description/memo
- Amount
- Debit account
- Credit account
- Category tags (optional)
- Attachments (receipts, optional)

#### Transaction Types (Simplified Views)
While underlying double-entry, provide simple interfaces for:

| Type | What it does |
|------|--------------|
| Income | Records money received (Bank ↔ Income account) |
| Expense | Records money spent (Expense account ↔ Bank/Credit Card) |
| Transfer | Moves money between accounts (Account ↔ Account) |
| Payment | Pay off a liability (Liability ↔ Bank) |

#### Transaction Features
- List transactions with filters (date range, account, type)
- Search transactions by description or amount
- Edit transactions
- Delete transactions
- Bulk import (CSV)

### 3. Bank/Credit Card Accounts

#### Bank Accounts
- Add multiple bank accounts
- Track balances
- Record deposits and withdrawals

#### Credit Cards
- Track credit card balances (as liabilities)
- Record charges and payments
- View outstanding balance

### 4. Reporting

#### Dashboard
- Net worth summary (Assets - Liabilities)
- Monthly income vs expenses
- Recent transactions
- Account balances overview

#### Reports
| Report | Description |
|--------|-------------|
| Income Statement | Income vs Expenses for a period |
| Balance Sheet | Assets, Liabilities, Equity at a point in time |
| Cash Flow | Money in vs money out |
| Expense by Category | Breakdown of spending |
| Monthly Trends | Income/expense trends over time |
| Account Ledger | Transaction history for any account |

### 5. Budgeting (Future Enhancement)

- Set monthly budgets per expense category
- Track actual vs budgeted
- Budget alerts/notifications

---

## Technical Requirements

### Database Schema (Core Tables)

```
users
  - id
  - email
  - password_digest
  - name
  - preferred_currency
  - timezone
  - created_at
  - updated_at

account_types
  - id
  - name (Asset, Liability, Income, Expense, Equity)
  - normal_balance (debit/credit)

accounts
  - id
  - user_id (foreign key)
  - account_type_id (foreign key)
  - name
  - description
  - currency
  - is_active
  - created_at
  - updated_at

transactions
  - id
  - user_id (foreign key)
  - date
  - description
  - reference_number (optional)
  - created_at
  - updated_at

transaction_entries (journal entries)
  - id
  - transaction_id (foreign key)
  - account_id (foreign key)
  - amount
  - entry_type (debit/credit)
  - created_at
  - updated_at

opening_balances
  - id
  - account_id (foreign key)
  - balance_date
  - amount
  - entry_type (debit/credit)
  - created_at
  - updated_at
```

### Business Rules

1. **Balance Integrity**: Total debits must equal total credits for every transaction
2. **User Isolation**: Users can only access their own data
3. **Account Balance Calculation**:
   - Assets/Expenses: Debits increase, Credits decrease
   - Liabilities/Income/Equity: Credits increase, Debits decrease
4. **Soft Deletes**: Accounts with transactions cannot be hard deleted
5. **Currency**: All amounts stored in smallest unit (cents/paise)

### Authentication & Authorization

- User registration and login
- Session management
- Password reset functionality
- All routes require authentication (except login/register)

---

## User Interface

### Navigation
- Dashboard (home)
- Accounts (list, create, view ledger)
- Transactions (list, create, import)
- Reports (various reports)
- Settings (profile, preferences)

### Design Principles
- Clean, minimal interface
- Mobile-responsive
- Quick entry for common transactions
- Clear visualization of financial status

---

## MVP Scope

### Phase 1 - Core
1. User authentication
2. Account management (CRUD)
3. Opening balances
4. Basic transaction recording
5. Account ledger view
6. Simple dashboard

### Phase 2 - Enhanced
1. Transaction categories/tags
2. Income statement report
3. Balance sheet report
4. Expense breakdown charts
5. CSV import

### Phase 3 - Advanced
1. Budgeting
2. Recurring transactions
3. Multi-currency support
4. Receipt attachments
5. Data export

---

## Summary

This Personal Money Manager adapts traditional double-entry bookkeeping for individual users. It provides:

- **Simplicity**: Easy interfaces for everyday transactions
- **Accuracy**: Double-entry ensures balanced books
- **Flexibility**: Customizable chart of accounts
- **Insights**: Reports to understand spending and net worth
- **Privacy**: User-isolated data with secure authentication
