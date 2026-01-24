# Personal Money Manager - Implementation Plan

## Overview

This document outlines the implementation strategy using a **sub-agent architecture** where independent tasks are executed in parallel by specialized sub-agents, while a supervisor agent coordinates and verifies the work.

## Architecture Principles

### Supervisor Agent (Main)
- Orchestrates the overall implementation
- Manages dependencies between phases
- Verifies sub-agent outputs
- Handles integration points
- Resolves conflicts between parallel work

### Sub-Agents (Workers)
- Execute isolated, well-defined tasks
- Work independently within their scope
- Report completion status and any blockers
- Follow established patterns and conventions

---

## Critical Path Analysis

```
                                    CRITICAL PATH
                                         │
    ┌────────────────────────────────────┼────────────────────────────────────┐
    │                                    │                                    │
    ▼                                    ▼                                    ▼
┌─────────┐                        ┌───────────┐                        ┌──────────┐
│ Phase 1 │ ──────────────────────▶│  Phase 2  │───────────────────────▶│ Phase 3  │
│Foundation│                       │  Services │                        │MCP Tools │
│ (Serial) │                       │ (Parallel)│                        │(Parallel)│
└─────────┘                        └───────────┘                        └──────────┘
     │                                   │                                    │
     │                                   │                              ┌─────┴─────┐
     │                                   │                              ▼           ▼
     │                                   │                         ┌────────┐  ┌────────┐
     │                                   │                         │Phase 4 │  │Phase 5 │
     │                                   │                         │  MCP   │  │ Web UI │
     │                                   │                         │Resources│ │(Parallel)│
     │                                   │                         └────────┘  └────────┘
     │                                   │                              │           │
     │                                   │                              └─────┬─────┘
     │                                   │                                    ▼
     │                                   │                              ┌──────────┐
     │                                   │                              │ Phase 6  │
     │                                   │                              │Integration│
     │                                   │                              │& Testing │
     │                                   │                              └──────────┘
```

### Critical Path (Longest Sequential Chain)
```
Foundation → Services → MCP Core Tools → Integration & Testing
```

This is the minimum path that determines total implementation time. All other work happens in parallel alongside this path.

---

## Phase 1: Foundation (Serial - Supervisor Agent)

**Why Serial**: Database schema and models are foundational. Everything else depends on them.

**Executor**: Supervisor Agent (establishes patterns for sub-agents to follow)

### Tasks

| ID | Task | Dependencies | Output |
|----|------|--------------|--------|
| 1.1 | Project setup (Rails new, gems) | None | Configured Rails app |
| 1.2 | Database schema design | 1.1 | Migration files |
| 1.3 | Run migrations | 1.2 | Database tables |
| 1.4 | AccountType model | 1.3 | `app/models/account_type.rb` |
| 1.5 | Account model | 1.4 | `app/models/account.rb` |
| 1.6 | Transaction model | 1.4 | `app/models/transaction.rb` |
| 1.7 | TransactionEntry model | 1.5, 1.6 | `app/models/transaction_entry.rb` |
| 1.8 | Seed data (account types, default accounts) | 1.7 | `db/seeds.rb` |
| 1.9 | MCP setup (fast-mcp initializer) | 1.1 | `config/initializers/fast_mcp.rb` |
| 1.10 | Base classes (ApplicationTool, ApplicationResource) | 1.9 | Base tool/resource classes |

### Deliverables
- Working Rails app with database
- All models with associations and validations
- MCP infrastructure ready
- Seed data for testing

### Verification Checklist
- [ ] `rails db:migrate` runs without errors
- [ ] `rails db:seed` populates account types and default accounts
- [ ] Models pass unit tests for validations
- [ ] MCP server starts at `/mcp` endpoint

---

## Phase 2: Services (Parallel - 3 Sub-Agents)

**Why Parallel**: Services are independent of each other. They only depend on models.

**Dependency**: Phase 1 complete

### Sub-Agent Assignment

```
┌─────────────────────────────────────────────────────────────────┐
│                         PHASE 2                                 │
│                    (Can run in parallel)                        │
├─────────────────┬─────────────────────┬─────────────────────────┤
│   Sub-Agent 2A  │    Sub-Agent 2B     │     Sub-Agent 2C        │
│ AccountService  │ TransactionService  │    ReportService        │
├─────────────────┼─────────────────────┼─────────────────────────┤
│ • create_account│ • create_transaction│ • balance_sheet         │
│ • update_account│ • record_expense    │ • income_statement      │
│ • list_accounts │ • record_income     │ • account_ledger        │
│ • get_balance   │ • record_transfer   │ • expense_summary       │
│ • set_opening_  │ • delete_transaction│ • net_worth             │
│   balance       │ • validate_entries  │ • monthly_trend         │
└─────────────────┴─────────────────────┴─────────────────────────┘
```

### Sub-Agent 2A: AccountService

| ID | Task | Output |
|----|------|--------|
| 2A.1 | Create `AccountService` class | `app/services/account_service.rb` |
| 2A.2 | Implement `create_account` | Method with validations |
| 2A.3 | Implement `update_account` | Method with validations |
| 2A.4 | Implement `list_accounts` | Method with filtering |
| 2A.5 | Implement `get_account_with_balance` | Balance calculation |
| 2A.6 | Implement `set_opening_balance` | Creates balanced transaction |
| 2A.7 | Implement `deactivate_account` | Soft delete logic |
| 2A.8 | Write unit tests | `test/services/account_service_test.rb` |

### Sub-Agent 2B: TransactionService

| ID | Task | Output |
|----|------|--------|
| 2B.1 | Create `TransactionService` class | `app/services/transaction_service.rb` |
| 2B.2 | Implement `validate_entries!` | Balance validation |
| 2B.3 | Implement `create_transaction` | Core method with validations |
| 2B.4 | Implement `record_expense` | Simplified expense recording |
| 2B.5 | Implement `record_income` | Simplified income recording |
| 2B.6 | Implement `record_transfer` | Account-to-account transfer |
| 2B.7 | Implement `update_transaction` | Update with re-validation |
| 2B.8 | Implement `delete_transaction` | Cascading delete |
| 2B.9 | Implement `list_transactions` | Filtering and pagination |
| 2B.10 | Write unit tests | `test/services/transaction_service_test.rb` |

### Sub-Agent 2C: ReportService

| ID | Task | Output |
|----|------|--------|
| 2C.1 | Create `ReportService` class | `app/services/report_service.rb` |
| 2C.2 | Implement `balance_sheet` | Assets, Liabilities, Equity |
| 2C.3 | Implement `income_statement` | Income vs Expenses for period |
| 2C.4 | Implement `account_ledger` | Entries for an account |
| 2C.5 | Implement `net_worth` | Assets - Liabilities |
| 2C.6 | Implement `expense_summary` | Group by category |
| 2C.7 | Implement `monthly_trend` | Aggregated by month |
| 2C.8 | Write unit tests | `test/services/report_service_test.rb` |

### Verification Checklist (Supervisor)
- [ ] All three services created with consistent patterns
- [ ] All unit tests pass
- [ ] TransactionService enforces balance integrity
- [ ] ReportService calculations are accurate

---

## Phase 3: MCP Tools - Core (Parallel - 3 Sub-Agents)

**Why Parallel**: Tools are independent. Each tool calls services.

**Dependency**: Phase 2 complete (services available)

### Sub-Agent Assignment

```
┌─────────────────────────────────────────────────────────────────┐
│                         PHASE 3                                 │
│                    (Can run in parallel)                        │
├─────────────────┬─────────────────────┬─────────────────────────┤
│   Sub-Agent 3A  │    Sub-Agent 3B     │     Sub-Agent 3C        │
│  Account Tools  │ Transaction Tools   │    Report Tools         │
├─────────────────┼─────────────────────┼─────────────────────────┤
│ • list_accounts │ • list_transactions │ • get_balance_sheet     │
│ • get_account   │ • get_transaction   │ • get_income_statement  │
│ • create_account│ • create_transaction│ • get_account_ledger    │
│ • update_account│ • record_expense    │ • get_net_worth         │
│ • deactivate_   │ • record_income     │ • get_expense_summary   │
│   account       │ • record_transfer   │ • get_monthly_trend     │
│ • set_opening_  │ • update_transaction│                         │
│   balance       │ • delete_transaction│                         │
└─────────────────┴─────────────────────┴─────────────────────────┘
```

### Sub-Agent 3A: Account MCP Tools

| ID | Task | Output |
|----|------|--------|
| 3A.1 | Create `ListAccountsTool` | `app/tools/accounts/list_accounts_tool.rb` |
| 3A.2 | Create `GetAccountTool` | `app/tools/accounts/get_account_tool.rb` |
| 3A.3 | Create `CreateAccountTool` | `app/tools/accounts/create_account_tool.rb` |
| 3A.4 | Create `UpdateAccountTool` | `app/tools/accounts/update_account_tool.rb` |
| 3A.5 | Create `DeactivateAccountTool` | `app/tools/accounts/deactivate_account_tool.rb` |
| 3A.6 | Create `SetOpeningBalanceTool` | `app/tools/accounts/set_opening_balance_tool.rb` |
| 3A.7 | Write integration tests | Test MCP tool invocations |

### Sub-Agent 3B: Transaction MCP Tools

| ID | Task | Output |
|----|------|--------|
| 3B.1 | Create `ListTransactionsTool` | `app/tools/transactions/list_transactions_tool.rb` |
| 3B.2 | Create `GetTransactionTool` | `app/tools/transactions/get_transaction_tool.rb` |
| 3B.3 | Create `CreateTransactionTool` | `app/tools/transactions/create_transaction_tool.rb` |
| 3B.4 | Create `RecordExpenseTool` | `app/tools/transactions/record_expense_tool.rb` |
| 3B.5 | Create `RecordIncomeTool` | `app/tools/transactions/record_income_tool.rb` |
| 3B.6 | Create `RecordTransferTool` | `app/tools/transactions/record_transfer_tool.rb` |
| 3B.7 | Create `UpdateTransactionTool` | `app/tools/transactions/update_transaction_tool.rb` |
| 3B.8 | Create `DeleteTransactionTool` | `app/tools/transactions/delete_transaction_tool.rb` |
| 3B.9 | Write integration tests | Test MCP tool invocations |

### Sub-Agent 3C: Report MCP Tools

| ID | Task | Output |
|----|------|--------|
| 3C.1 | Create `GetBalanceSheetTool` | `app/tools/reports/get_balance_sheet_tool.rb` |
| 3C.2 | Create `GetIncomeStatementTool` | `app/tools/reports/get_income_statement_tool.rb` |
| 3C.3 | Create `GetAccountLedgerTool` | `app/tools/reports/get_account_ledger_tool.rb` |
| 3C.4 | Create `GetNetWorthTool` | `app/tools/reports/get_net_worth_tool.rb` |
| 3C.5 | Create `GetExpenseSummaryTool` | `app/tools/reports/get_expense_summary_tool.rb` |
| 3C.6 | Create `GetMonthlyTrendTool` | `app/tools/reports/get_monthly_trend_tool.rb` |
| 3C.7 | Write integration tests | Test MCP tool invocations |

### Verification Checklist (Supervisor)
- [ ] All tools follow consistent argument patterns
- [ ] All tools return structured responses (success/error)
- [ ] Error messages are helpful for AI clients
- [ ] Tools are registered with MCP server
- [ ] Integration tests pass

---

## Phase 4: MCP Resources & Prompts (Parallel - 2 Sub-Agents)

**Why Parallel**: Resources and Prompts are independent of each other.

**Dependency**: Phase 3 complete (tools available for prompts to reference)

### Sub-Agent Assignment

```
┌─────────────────────────────────────────────────────────────────┐
│                         PHASE 4                                 │
│                    (Can run in parallel)                        │
├─────────────────────────────────┬───────────────────────────────┤
│         Sub-Agent 4A            │         Sub-Agent 4B          │
│         MCP Resources           │         MCP Prompts           │
├─────────────────────────────────┼───────────────────────────────┤
│ • account_types resource        │ • record_from_statement       │
│ • chart_of_accounts resource    │ • monthly_review              │
│ • account_balance resource      │ • categorize_transaction      │
│ • recent_transactions resource  │                               │
│ • dashboard resource            │                               │
└─────────────────────────────────┴───────────────────────────────┘
```

### Sub-Agent 4A: MCP Resources

| ID | Task | Output |
|----|------|--------|
| 4A.1 | Create `AccountTypesResource` | `app/resources/account_types_resource.rb` |
| 4A.2 | Create `ChartOfAccountsResource` | `app/resources/chart_of_accounts_resource.rb` |
| 4A.3 | Create `AccountBalanceResource` | `app/resources/account_balance_resource.rb` |
| 4A.4 | Create `RecentTransactionsResource` | `app/resources/recent_transactions_resource.rb` |
| 4A.5 | Create `DashboardResource` | `app/resources/dashboard_resource.rb` |
| 4A.6 | Write tests | Resource output tests |

### Sub-Agent 4B: MCP Prompts

| ID | Task | Output |
|----|------|--------|
| 4B.1 | Create `RecordFromStatementPrompt` | `app/prompts/record_from_statement_prompt.rb` |
| 4B.2 | Create `MonthlyReviewPrompt` | `app/prompts/monthly_review_prompt.rb` |
| 4B.3 | Create `CategorizeTransactionPrompt` | `app/prompts/categorize_transaction_prompt.rb` |
| 4B.4 | Write tests | Prompt template tests |

### Verification Checklist (Supervisor)
- [ ] Resources return valid JSON
- [ ] Resources are registered with MCP server
- [ ] Prompts provide useful context for AI
- [ ] All tests pass

---

## Phase 4.5: Classification System (Serial - Supervisor Agent)

**Why Serial**: Core classification logic needs careful implementation. Supervisor establishes patterns.

**Dependency**: Phase 4B complete (prompts infrastructure available)

**Note**: Can run in parallel with Phase 5 (Web UI)

### Tasks

| ID | Task | Output |
|----|------|--------|
| 4.5.1 | Create `classification_prompt.md` | `app/prompts/classification_prompt.md` |
| 4.5.2 | Create `ClassificationService` | `app/services/classification_service.rb` |
| 4.5.3 | Implement `claude_code_available?` method | Checks if `claude` CLI exists |
| 4.5.4 | Implement `run_claude_code` method | Executes prompt via CLI |
| 4.5.5 | Implement `classify` method | Returns suggested accounts with confidence |
| 4.5.6 | Implement `build_full_prompt` method | Combines base prompt + accounts + transaction |
| 4.5.7 | Create `ClassifyTransactionTool` | `app/tools/classification/classify_transaction_tool.rb` |
| 4.5.8 | Create `BulkClassifyTool` | `app/tools/classification/bulk_classify_tool.rb` |
| 4.5.9 | Add CLI availability check to Web UI | Show warning if CLI not available |
| 4.5.10 | Write unit tests | `test/services/classification_service_test.rb` |
| 4.5.11 | Write integration tests | Test classification workflow |

### Prompt Structure

```
app/
└── prompts/
    └── classification_prompt.md      # Prompt used for classification
```

### Deliverables

1. **ClassificationService** with methods:
   - `claude_code_available?` → checks if CLI is installed
   - `run_claude_code(prompt)` → executes prompt via CLI
   - `classify(description:, amount:, merchant:)` → suggested accounts with confidence
   - `build_full_prompt` → combines base prompt + accounts + transaction
   - `parse_classification_response` → extracts JSON from CLI output

2. **MCP Tools**:
   - `classify_transaction` - get account suggestions (returns error if CLI unavailable)
   - `bulk_classify` - classify multiple transactions

3. **Classification Prompt** with:
   - All expense/income accounts listed
   - Basic merchant → account mappings
   - Amount-based heuristics
   - JSON output format specification

4. **Web UI Integration**:
   - Check CLI availability on relevant pages
   - Show warning banner if unavailable
   - Disable auto-classify buttons when CLI not present

### Verification Checklist (Supervisor)
- [ ] `claude_code_available?` correctly detects CLI presence
- [ ] Classification returns structured JSON with confidence scores
- [ ] Graceful error when CLI not available (MCP and Web UI)
- [ ] Prompt file loads correctly
- [ ] All MCP tools registered and working
- [ ] Unit and integration tests pass

---

## Phase 5: Web UI (Parallel - 4 Sub-Agents)

**Why Parallel**: Each UI section is independent (different controllers/views).

**Dependency**: Phase 2 complete (services available)

**Note**: Can run in parallel with Phases 3 & 4.

### Sub-Agent Assignment

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                              PHASE 5                                        │
│                         (Can run in parallel)                               │
├─────────────────┬─────────────────┬─────────────────┬───────────────────────┤
│  Sub-Agent 5A   │  Sub-Agent 5B   │  Sub-Agent 5C   │    Sub-Agent 5D       │
│    Layout &     │    Accounts     │  Transactions   │      Reports          │
│   Dashboard     │      UI         │       UI        │        UI             │
├─────────────────┼─────────────────┼─────────────────┼───────────────────────┤
│ • Application   │ • Accounts      │ • Transactions  │ • Reports controller  │
│   layout        │   controller    │   controller    │ • Balance sheet view  │
│ • Navigation    │ • Index view    │ • Index view    │ • Income statement    │
│ • Dashboard     │ • Show view     │ • Show view     │   view                │
│   controller    │ • New/Edit forms│ • Expense form  │ • Expense summary     │
│ • Dashboard view│ • Account picker│ • Income form   │   view                │
│ • Tailwind setup│   component     │ • Transfer form │ • Monthly trend view  │
│                 │                 │ • Journal form  │ • Ledger view         │
└─────────────────┴─────────────────┴─────────────────┴───────────────────────┘
```

### Sub-Agent 5A: Layout & Dashboard

| ID | Task | Output |
|----|------|--------|
| 5A.1 | Setup Tailwind CSS | `app/assets/stylesheets/application.tailwind.css` |
| 5A.2 | Create application layout | `app/views/layouts/application.html.erb` |
| 5A.3 | Create navigation partial | `app/views/layouts/_navigation.html.erb` |
| 5A.4 | Create `DashboardController` | `app/controllers/dashboard_controller.rb` |
| 5A.5 | Create dashboard view | `app/views/dashboard/index.html.erb` |
| 5A.6 | Add net worth display | Dashboard component |
| 5A.7 | Add monthly summary chart | Dashboard component |
| 5A.8 | Add recent transactions list | Dashboard component |
| 5A.9 | Setup routes | `config/routes.rb` (dashboard routes) |

### Sub-Agent 5B: Accounts UI

| ID | Task | Output |
|----|------|--------|
| 5B.1 | Create `AccountsController` | `app/controllers/accounts_controller.rb` |
| 5B.2 | Create accounts index view | `app/views/accounts/index.html.erb` |
| 5B.3 | Create account show view | `app/views/accounts/show.html.erb` |
| 5B.4 | Create account new/edit forms | `app/views/accounts/new.html.erb`, `edit.html.erb` |
| 5B.5 | Create account picker component | `app/views/components/_account_picker.html.erb` |
| 5B.6 | Create Stimulus controller for picker | `app/javascript/controllers/account_picker_controller.js` |
| 5B.7 | Setup routes | `config/routes.rb` (account routes) |
| 5B.8 | Write system tests | `test/system/accounts_test.rb` |

### Sub-Agent 5C: Transactions UI

| ID | Task | Output |
|----|------|--------|
| 5C.1 | Create `TransactionsController` | `app/controllers/transactions_controller.rb` |
| 5C.2 | Create transactions index view | `app/views/transactions/index.html.erb` |
| 5C.3 | Create transaction show view | `app/views/transactions/show.html.erb` |
| 5C.4 | Create expense form | `app/views/transactions/new_expense.html.erb` |
| 5C.5 | Create income form | `app/views/transactions/new_income.html.erb` |
| 5C.6 | Create transfer form | `app/views/transactions/new_transfer.html.erb` |
| 5C.7 | Create journal entry form | `app/views/transactions/new_journal.html.erb` |
| 5C.8 | Create transaction form Stimulus controller | `app/javascript/controllers/transaction_form_controller.js` |
| 5C.9 | Setup routes | `config/routes.rb` (transaction routes) |
| 5C.10 | Write system tests | `test/system/transactions_test.rb` |

### Sub-Agent 5D: Reports UI

| ID | Task | Output |
|----|------|--------|
| 5D.1 | Create `ReportsController` | `app/controllers/reports_controller.rb` |
| 5D.2 | Create balance sheet view | `app/views/reports/balance_sheet.html.erb` |
| 5D.3 | Create income statement view | `app/views/reports/income_statement.html.erb` |
| 5D.4 | Create expense summary view | `app/views/reports/expense_summary.html.erb` |
| 5D.5 | Create monthly trend view | `app/views/reports/monthly_trend.html.erb` |
| 5D.6 | Create account ledger view | `app/views/reports/ledger.html.erb` |
| 5D.7 | Add print-friendly styles | Print CSS |
| 5D.8 | Setup routes | `config/routes.rb` (report routes) |
| 5D.9 | Write system tests | `test/system/reports_test.rb` |

### Verification Checklist (Supervisor)
- [ ] All views use consistent Tailwind styling
- [ ] Navigation works across all pages
- [ ] Forms validate and show errors properly
- [ ] Transaction forms enforce balance (JS validation)
- [ ] All system tests pass

---

## Phase 6: Integration & Testing (Serial - Supervisor Agent)

**Why Serial**: Integration requires all components. Supervisor verifies everything works together.

**Dependency**: Phases 3, 4, 5 complete

### Tasks

| ID | Task | Description |
|----|------|-------------|
| 6.1 | End-to-end MCP testing | Test full MCP workflow with mock AI client |
| 6.2 | End-to-end Web UI testing | Test full user journeys |
| 6.3 | Cross-interface testing | Create via MCP, verify in Web UI and vice versa |
| 6.4 | Data integrity audit | Run AuditService, verify all transactions balance |
| 6.5 | Performance testing | Test with realistic data volume |
| 6.6 | Error handling review | Verify graceful error handling in all paths |
| 6.7 | Documentation | README, setup instructions, MCP client config examples |
| 6.8 | Final cleanup | Remove debug code, optimize queries |

### Verification Checklist (Final)
- [ ] All unit tests pass
- [ ] All integration tests pass
- [ ] All system tests pass
- [ ] MCP server responds correctly to all tools
- [ ] Web UI is fully functional
- [ ] Data integrity maintained across both interfaces
- [ ] Documentation is complete

---

## Execution Timeline (Gantt View)

```
Phase            │ Week 1      │ Week 2      │ Week 3      │ Week 4
─────────────────┼─────────────┼─────────────┼─────────────┼─────────────
                 │             │             │             │
P1: Foundation   │ ████████    │             │             │
    (Serial)     │ Supervisor  │             │             │
                 │             │             │             │
P2: Services     │         ████████████      │             │
    (Parallel)   │         2A  2B  2C        │             │
                 │             │             │             │
P3: MCP Tools    │             │ ████████████████          │
    (Parallel)   │             │ 3A   3B   3C│             │
                 │             │             │             │
P4: MCP Res/Pro  │             │         ████████         │
    (Parallel)   │             │         4A  4B           │
                 │             │             │             │
P4.5: Classify   │             │             │ ████████   │
    (Serial)     │             │             │ Supervisor │
                 │             │             │             │
P5: Web UI       │             │ ████████████████████████ │
    (Parallel)   │             │ 5A  5B  5C  5D           │
                 │             │             │             │
P6: Integration  │             │             │         ████████████
    (Serial)     │             │             │         Supervisor
                 │             │             │             │
```

---

## Sub-Agent Specifications

### Input for Each Sub-Agent

When spawning a sub-agent, provide:

```yaml
sub_agent_task:
  phase: "Phase X"
  agent_id: "XY"
  name: "Descriptive Name"
  dependencies:
    - "List of completed phases/tasks"
  scope:
    files_to_create:
      - "path/to/file1.rb"
      - "path/to/file2.rb"
    patterns_to_follow:
      - "Reference existing similar files"
    services_available:
      - "AccountService"
      - "TransactionService"
  acceptance_criteria:
    - "Criterion 1"
    - "Criterion 2"
  conventions:
    - "Use service layer for business logic"
    - "Return structured responses from MCP tools"
    - "Follow existing code style"
```

### Output from Each Sub-Agent

Each sub-agent reports:

```yaml
sub_agent_result:
  agent_id: "XY"
  status: "complete|blocked|failed"
  files_created:
    - "path/to/file1.rb"
    - "path/to/file2.rb"
  files_modified:
    - "path/to/existing_file.rb"
  tests_status:
    total: 10
    passed: 10
    failed: 0
  blockers: []
  notes: "Any relevant observations"
```

---

## Dependency Graph (Detailed)

```
1.1 Project Setup
 │
 ├─▶ 1.2 Schema Design
 │    │
 │    └─▶ 1.3 Run Migrations
 │         │
 │         ├─▶ 1.4 AccountType Model
 │         │    │
 │         │    ├─▶ 1.5 Account Model ─────────────────────┐
 │         │    │                                          │
 │         │    └─▶ 1.6 Transaction Model ─────────────────┤
 │         │                                               │
 │         └─▶ 1.7 TransactionEntry Model ◀────────────────┘
 │              │
 │              └─▶ 1.8 Seed Data
 │
 └─▶ 1.9 MCP Setup
      │
      └─▶ 1.10 Base Classes
           │
           ├───────────────────────────────────────────────┐
           │                                               │
           ▼                                               ▼
    ┌──────────────┐                              ┌──────────────┐
    │   Phase 2    │                              │   Phase 5    │
    │   Services   │                              │   Web UI     │
    │  (Parallel)  │                              │  (Parallel)  │
    └──────┬───────┘                              └──────┬───────┘
           │                                             │
           ▼                                             │
    ┌──────────────┐                                     │
    │   Phase 3    │                                     │
    │  MCP Tools   │                                     │
    │  (Parallel)  │                                     │
    └──────┬───────┘                                     │
           │                                             │
           ▼                                             │
    ┌──────────────┐                                     │
    │   Phase 4    │                                     │
    │MCP Resources │                                     │
    │  (Parallel)  │                                     │
    └──────┬───────┘                                     │
           │                                             │
           └─────────────────┬───────────────────────────┘
                             │
                             ▼
                      ┌──────────────┐
                      │   Phase 6    │
                      │ Integration  │
                      │   (Serial)   │
                      └──────────────┘
```

---

## Supervisor Checkpoints

The supervisor agent verifies at these points:

| Checkpoint | After | Verification |
|------------|-------|--------------|
| CP1 | Phase 1 | Models work, MCP server starts, seed data loads |
| CP2 | Phase 2 | All services have tests, TransactionService enforces balance |
| CP3 | Phase 3 | All MCP tools work, return proper error messages |
| CP4 | Phase 4 | Resources return valid data, prompts are registered |
| CP5 | Phase 5 | Web UI is functional, forms validate properly |
| CP6 | Phase 6 | Full integration works, all tests pass |

---

## Parallel Execution Summary

| Phase | Sub-Agents | Can Parallelize With |
|-------|------------|----------------------|
| Phase 1 | Supervisor only | None (foundation) |
| Phase 2 | 3 sub-agents (2A, 2B, 2C) | None (needs Phase 1) |
| Phase 3 | 3 sub-agents (3A, 3B, 3C) | Phase 5 |
| Phase 4 | 2 sub-agents (4A, 4B) | Phase 5 |
| Phase 5 | 4 sub-agents (5A, 5B, 5C, 5D) | Phases 3, 4 |
| Phase 6 | Supervisor only | None (integration) |

**Maximum Parallelism**:
- After Phase 2: Up to 7 sub-agents can work simultaneously (3A, 3B, 3C, 4A, 4B, 5A, 5B, 5C, 5D)
- In practice: 5-7 depending on Phase 4 timing

---

## Verification Tools

### Playwright MCP for UI Testing

The Supervisor agent has access to Playwright MCP for automated UI verification. This will be used in:

- **Phase 5 (Web UI)**: Verify each sub-agent's UI work
- **Phase 6 (Integration)**: End-to-end UI testing

#### Playwright Verification Tasks

| Task | Tools Used |
|------|------------|
| Navigate to pages | `browser_navigate` |
| Capture page state | `browser_snapshot` (accessibility tree) |
| Take visual screenshots | `browser_take_screenshot` |
| Fill and submit forms | `browser_fill_form`, `browser_click` |
| Verify form validation | `browser_type`, check error messages |
| Test transaction balance validation | Fill unbalanced entries, verify submit disabled |
| Test navigation flow | `browser_click` through pages |
| Check console for errors | `browser_console_messages` |
| Verify network requests | `browser_network_requests` |

#### Example: Verify Expense Form

```
1. browser_navigate → http://localhost:3000/transactions/new_expense
2. browser_snapshot → Capture form structure
3. browser_fill_form → Fill date, description, amount, accounts
4. browser_snapshot → Verify balance status shows "Balanced"
5. browser_click → Submit button
6. browser_wait_for → Success message
7. browser_navigate → http://localhost:3000/transactions
8. browser_snapshot → Verify new transaction in list
```

#### Example: Verify MCP + UI Integration

```
1. Use MCP tool to create transaction (record_expense)
2. browser_navigate → http://localhost:3000/transactions
3. browser_snapshot → Verify transaction appears in Web UI
4. browser_navigate → http://localhost:3000/dashboard
5. browser_snapshot → Verify dashboard reflects new expense
```

---

## Risk Mitigation

| Risk | Mitigation |
|------|------------|
| Sub-agent creates inconsistent patterns | Supervisor provides reference implementations in Phase 1 |
| Integration conflicts between parallel work | Clear interface contracts (services), supervisor reviews |
| MCP tool errors not helpful for AI | Standardized error response format, tested with mock AI |
| Web UI and MCP diverge in behavior | Both use same service layer |
| Balance validation bypassed | Multiple validation layers, integration tests verify |
| UI bugs not caught | Playwright MCP for automated UI verification |

---

## Getting Started

1. **Supervisor**: Execute Phase 1 sequentially, establishing all patterns
2. **Supervisor**: Spawn Phase 2 sub-agents in parallel
3. **Supervisor**: At CP2, spawn Phase 3 + Phase 5 sub-agents in parallel
4. **Supervisor**: At CP3, spawn Phase 4 sub-agents
5. **Supervisor**: At CP4 + CP5, begin Phase 6 integration
6. **Supervisor**: Final verification at CP6
