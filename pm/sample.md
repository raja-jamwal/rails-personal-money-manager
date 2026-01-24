# Sample: Tracking Multiple Bank Accounts and Expenses

This document illustrates how the Personal Money Manager tracks transactions across multiple bank accounts using double-entry bookkeeping.

---

## Scenario

A user has the following accounts:
- **HDFC Savings** (Bank/Asset account)
- **SBI Salary** (Bank/Asset account)
- **ICICI Credit Card** (Liability account)

---

## How Accounts Look in the Database

```
accounts table:
┌────┬──────────────────┬──────────────┐
│ id │ name             │ account_type │
├────┼──────────────────┼──────────────┤
│ 1  │ HDFC Savings     │ Asset        │
│ 2  │ SBI Salary       │ Asset        │
│ 3  │ ICICI Credit Card│ Liability    │
│ 4  │ Groceries        │ Expense      │
│ 5  │ Dining Out       │ Expense      │
│ 6  │ Salary           │ Income       │
└────┴──────────────────┴──────────────┘
```

---

## Example Transactions

### 1. Salary credited to SBI account - ₹50,000

**What happened:** Employer deposited monthly salary into SBI account.

```
transactions table:
┌────┬────────────┬────────────────┬─────────────────────────────────┬─────────────────────────────────────────────┐
│ id │ date       │ description    │ notes                           │ metadata (JSON)                             │
├────┼────────────┼────────────────┼─────────────────────────────────┼─────────────────────────────────────────────┤
│ 1  │ 2026-01-01 │ January Salary │ Monthly salary from Acme Corp   │ {"employer": "Acme Corp", "pay_period":     │
│    │            │                │ after tax deductions            │  "Jan 2026", "gross": 6500000, "tax": 1500000}│
└────┴────────────┴────────────────┴─────────────────────────────────┴─────────────────────────────────────────────┘

transaction_entries table:
┌────┬────────────────┬────────────┬─────────┬────────────┐
│ id │ transaction_id │ account_id │ amount  │ entry_type │
├────┼────────────────┼────────────┼─────────┼────────────┤
│ 1  │ 1              │ 2 (SBI)    │ 5000000 │ debit      │  ← Bank increases
│ 2  │ 1              │ 6 (Salary) │ 5000000 │ credit     │  ← Income increases
└────┴────────────────┴────────────┴─────────┴────────────┘
```

**Note:** Amounts are in paise (₹50,000 = 5000000 paise)

**Effect:**
- SBI Salary balance: +₹50,000
- Total Income: +₹50,000

---

### 2. Bought groceries from HDFC - ₹2,000

**What happened:** Paid for groceries using HDFC debit card.

```
transactions table:
┌────┬────────────┬─────────────────────┬─────────────────────────────────┬──────────────────────────────────────────────────┐
│ id │ date       │ description         │ notes                           │ metadata (JSON)                                  │
├────┼────────────┼─────────────────────┼─────────────────────────────────┼──────────────────────────────────────────────────┤
│ 2  │ 2026-01-05 │ BigBasket groceries │ Weekly grocery shopping -       │ {"merchant": "BigBasket", "tags": ["groceries", │
│    │            │                     │ rice, dal, vegetables, fruits   │  "essentials"], "order_id": "BB123456"}          │
└────┴────────────┴─────────────────────┴─────────────────────────────────┴──────────────────────────────────────────────────┘

transaction_entries table:
┌────┬────────────────┬──────────────┬────────┬────────────┐
│ id │ transaction_id │ account_id   │ amount │ entry_type │
├────┼────────────────┼──────────────┼────────┼────────────┤
│ 3  │ 2              │ 4 (Groceries)│ 200000 │ debit      │  ← Expense increases
│ 4  │ 2              │ 1 (HDFC)     │ 200000 │ credit     │  ← Bank decreases
└────┴────────────────┴──────────────┴────────┴────────────┘
```

**Effect:**
- HDFC Savings balance: -₹2,000
- Groceries expense: +₹2,000

---

### 3. Dinner paid via credit card - ₹1,500

**What happened:** Paid for dinner at a restaurant using ICICI credit card.

```
transactions table:
┌────┬────────────┬────────────────────┬─────────────────────────────────┬──────────────────────────────────────────────────┐
│ id │ date       │ description        │ notes                           │ metadata (JSON)                                  │
├────┼────────────┼────────────────────┼─────────────────────────────────┼──────────────────────────────────────────────────┤
│ 3  │ 2026-01-07 │ Dinner at Mainland │ Birthday dinner with family,    │ {"merchant": "Mainland China", "location":       │
│    │            │ China              │ 4 people                        │  "Koramangala", "tags": ["dining", "family"]}    │
└────┴────────────┴────────────────────┴─────────────────────────────────┴──────────────────────────────────────────────────┘

transaction_entries table:
┌────┬────────────────┬────────────────┬────────┬────────────┐
│ id │ transaction_id │ account_id     │ amount │ entry_type │
├────┼────────────────┼────────────────┼────────┼────────────┤
│ 5  │ 3              │ 5 (Dining Out) │ 150000 │ debit      │  ← Expense increases
│ 6  │ 3              │ 3 (ICICI CC)   │ 150000 │ credit     │  ← Liability increases
└────┴────────────────┴────────────────┴────────┴────────────┘
```

**Effect:**
- ICICI Credit Card balance (owed): +₹1,500
- Dining Out expense: +₹1,500

---

### 4. Transfer from SBI to HDFC - ₹10,000

**What happened:** Transferred money between own accounts.

```
transactions table:
┌────┬────────────┬──────────────────┬─────────────────────────────────┬──────────────────────────────────────────────────┐
│ id │ date       │ description      │ notes                           │ metadata (JSON)                                  │
├────┼────────────┼──────────────────┼─────────────────────────────────┼──────────────────────────────────────────────────┤
│ 4  │ 2026-01-10 │ Transfer to HDFC │ Moving funds for upcoming       │ {"transfer_type": "internal", "tags":            │
│    │            │                  │ rent payment                    │  ["transfer"], "reference": "IMPS123456"}        │
└────┴────────────┴──────────────────┴─────────────────────────────────┴──────────────────────────────────────────────────┘

transaction_entries table:
┌────┬────────────────┬────────────┬─────────┬────────────┐
│ id │ transaction_id │ account_id │ amount  │ entry_type │
├────┼────────────────┼────────────┼─────────┼────────────┤
│ 7  │ 4              │ 1 (HDFC)   │ 1000000 │ debit      │  ← HDFC increases
│ 8  │ 4              │ 2 (SBI)    │ 1000000 │ credit     │  ← SBI decreases
└────┴────────────────┴────────────┴─────────┴────────────┘
```

**Effect:**
- HDFC Savings balance: +₹10,000
- SBI Salary balance: -₹10,000
- Net change: ₹0 (just moved between accounts)

---

### 5. Pay credit card bill from HDFC - ₹1,500

**What happened:** Paid off credit card balance using HDFC account.

```
transactions table:
┌────┬────────────┬──────────────────┬─────────────────────────────────┬──────────────────────────────────────────────────┐
│ id │ date       │ description      │ notes                           │ metadata (JSON)                                  │
├────┼────────────┼──────────────────┼─────────────────────────────────┼──────────────────────────────────────────────────┤
│ 5  │ 2026-01-15 │ ICICI CC Payment │ Full payment for January        │ {"payment_type": "credit_card", "card_last_4":   │
│    │            │                  │ statement                       │  "4532", "tags": ["payment"], "autopay": false}  │
└────┴────────────┴──────────────────┴─────────────────────────────────┴──────────────────────────────────────────────────┘

transaction_entries table:
┌────┬────────────────┬──────────────┬────────┬────────────┐
│ id │ transaction_id │ account_id   │ amount │ entry_type │
├────┼────────────────┼──────────────┼────────┼────────────┤
│ 9  │ 5              │ 3 (ICICI CC) │ 150000 │ debit      │  ← Liability decreases
│ 10 │ 5              │ 1 (HDFC)     │ 150000 │ credit     │  ← Bank decreases
└────┴────────────────┴──────────────┴────────┴────────────┘
```

**Effect:**
- HDFC Savings balance: -₹1,500
- ICICI Credit Card balance (owed): -₹1,500 (now ₹0)

---

## Calculating Balances

### Asset Accounts (Banks)

For asset accounts, balance = total debits - total credits

```sql
-- HDFC Savings balance
SELECT
  SUM(CASE WHEN entry_type = 'debit' THEN amount ELSE 0 END) -
  SUM(CASE WHEN entry_type = 'credit' THEN amount ELSE 0 END) as balance
FROM transaction_entries
WHERE account_id = 1;  -- HDFC
```

**HDFC Savings:**
- Debits: ₹10,000 (transfer in)
- Credits: ₹2,000 (groceries) + ₹1,500 (CC payment) = ₹3,500
- Balance: ₹10,000 - ₹3,500 = **₹6,500**

**SBI Salary:**
- Debits: ₹50,000 (salary)
- Credits: ₹10,000 (transfer out)
- Balance: ₹50,000 - ₹10,000 = **₹40,000**

### Liability Accounts (Credit Cards)

For liability accounts, balance = total credits - total debits

```sql
-- Credit card balance (what you owe)
SELECT
  SUM(CASE WHEN entry_type = 'credit' THEN amount ELSE 0 END) -
  SUM(CASE WHEN entry_type = 'debit' THEN amount ELSE 0 END) as balance
FROM transaction_entries
WHERE account_id = 3;  -- ICICI CC
```

**ICICI Credit Card:**
- Credits: ₹1,500 (dinner charge)
- Debits: ₹1,500 (payment)
- Balance: ₹1,500 - ₹1,500 = **₹0** (paid off)

### Expense Accounts

For expense accounts, balance = total debits - total credits

**Groceries:** ₹2,000
**Dining Out:** ₹1,500
**Total Expenses:** ₹3,500

### Income Accounts

For income accounts, balance = total credits - total debits

**Salary:** ₹50,000
**Total Income:** ₹50,000

---

## Summary After All Transactions

| Account | Type | Balance |
|---------|------|---------|
| HDFC Savings | Asset | ₹6,500 |
| SBI Salary | Asset | ₹40,000 |
| ICICI Credit Card | Liability | ₹0 |
| **Total Assets** | | **₹46,500** |
| **Total Liabilities** | | **₹0** |
| **Net Worth** | | **₹46,500** |

| Category | Amount |
|----------|--------|
| Total Income | ₹50,000 |
| Total Expenses | ₹3,500 |
| **Net Savings** | **₹46,500** |

---

## The Key Rules

| Account Type | Debit | Credit |
|--------------|-------|--------|
| Asset (Bank) | +increase | -decrease |
| Liability (Credit Card) | -decrease | +increase |
| Income | -decrease | +increase |
| Expense | +increase | -decrease |

This ensures every rupee is tracked - you always know which bank account was used and what expense category it went to.
