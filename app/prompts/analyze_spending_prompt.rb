# frozen_string_literal: true

# MCP Prompt for guiding AI to analyze spending patterns
# Explains how to use income_statement and account_summary tools
class AnalyzeSpendingPrompt < ApplicationPrompt
  prompt_name "analyze_spending"
  description "Guide for analyzing spending patterns using financial reports"

  arguments do
    argument :period, type: "string", description: "Time period to analyze (e.g., 'this month', 'last 30 days', '2024-01')", required: false
  end

  def render(period: nil)
    # Calculate sensible default dates based on period
    end_date = Date.today
    start_date = calculate_start_date(period)
    period_description = period || "the current month"

    <<~PROMPT
      To analyze spending for #{period_description}:

      ## Overview of Available Analysis Tools

      The Personal Money Manager provides several tools for spending analysis:

      1. **income_statement** - Shows income vs expenses for a period
      2. **account_summary** - Detailed breakdown for specific accounts
      3. **list_accounts** - Lists all accounts with current balances
      4. **list_transactions** - Shows individual transactions

      ## Step-by-Step Spending Analysis

      ### Step 1: Generate Income Statement
      Get an overview of income vs expenses for the period:
      ```
      income_statement(
        start_date: "#{start_date}",
        end_date: "#{end_date}"
      )
      ```

      This will show:
      - Total income by category
      - Total expenses by category
      - Net income (profit/loss)

      ### Step 2: Identify Major Expense Categories
      From the income statement, identify the expense categories with highest spending.
      Common expense categories include:
      - Groceries
      - Dining Out
      - Transportation
      - Utilities
      - Entertainment

      ### Step 3: Drill Down into Specific Categories
      For each high-spending category, get detailed transaction history:
      ```
      account_summary(
        account_id: <expense_account_id>,
        start_date: "#{start_date}",
        end_date: "#{end_date}"
      )
      ```

      This shows:
      - All transactions for that expense category
      - Running totals
      - Transaction details (date, description, amount)

      ### Step 4: Review Asset Account Activity
      Check spending from your payment accounts:
      ```
      account_summary(
        account_id: <bank_or_cash_account_id>,
        start_date: "#{start_date}",
        end_date: "#{end_date}"
      )
      ```

      This helps identify:
      - Where money is being spent from
      - Cash vs card spending patterns
      - Large individual transactions

      ### Step 5: Compare with Previous Periods (Optional)
      To identify trends, compare with the previous period:
      ```
      income_statement(
        start_date: "#{start_date - 1.month}",
        end_date: "#{start_date - 1.day}"
      )
      ```

      ## Suggested Date Ranges

      For #{period_description}, use:
      - **Start Date**: #{start_date}
      - **End Date**: #{end_date}

      Common analysis periods:
      - **This Month**: #{Date.today.beginning_of_month} to #{Date.today}
      - **Last Month**: #{(Date.today - 1.month).beginning_of_month} to #{(Date.today - 1.month).end_of_month}
      - **Last 30 Days**: #{Date.today - 30} to #{Date.today}
      - **This Quarter**: #{Date.today.beginning_of_quarter} to #{Date.today}
      - **Year to Date**: #{Date.today.beginning_of_year} to #{Date.today}

      ## Analysis Tips

      1. **Look for Unusual Patterns**
         - Expenses significantly higher than usual
         - Unexpected categories appearing
         - Missing regular expenses

      2. **Calculate Category Percentages**
         - What percentage of total spending goes to each category?
         - Are essential expenses (food, utilities) within budget?
         - How much goes to discretionary spending?

      3. **Track Against Budget Goals**
         - Compare actual spending to planned amounts
         - Identify categories that are over budget

      4. **Review Large Transactions**
         Use list_transactions with date filtering:
         ```
         list_transactions(
           start_date: "#{start_date}",
           end_date: "#{end_date}"
         )
         ```

      ## Example Analysis Workflow

      1. Run income statement for the period
      2. Note the top 3-5 expense categories by amount
      3. For each top category, run account_summary
      4. Look for patterns or unusual transactions
      5. Compare totals with previous periods
      6. Summarize findings with recommendations
    PROMPT
  end

  private

  # Calculate start date based on period string
  def calculate_start_date(period)
    return Date.today.beginning_of_month unless period

    case period.downcase
    when /this month/
      Date.today.beginning_of_month
    when /last month/
      (Date.today - 1.month).beginning_of_month
    when /last (\d+) days?/
      Date.today - Regexp.last_match(1).to_i
    when /this quarter/
      Date.today.beginning_of_quarter
    when /this year/, /ytd/, /year to date/
      Date.today.beginning_of_year
    when /(\d{4})-(\d{2})/
      Date.new(Regexp.last_match(1).to_i, Regexp.last_match(2).to_i, 1)
    else
      Date.today.beginning_of_month
    end
  end
end
