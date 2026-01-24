# frozen_string_literal: true

require "test_helper"

class AccountsHelperTest < ActionView::TestCase
  include AccountsHelper

  test "format_amount converts paise to rupees" do
    assert_equal "\u20B9 100.00", format_amount(10000, 'INR')
    assert_equal "\u20B9 0.50", format_amount(50, 'INR')
    assert_equal "\u20B9 1234.56", format_amount(123456, 'INR')
  end

  test "format_amount handles negative amounts" do
    assert_equal "-\u20B9 100.00", format_amount(-10000, 'INR')
  end

  test "format_amount works with different currencies" do
    assert_equal "$ 100.00", format_amount(10000, 'USD')
    assert_equal "\u20AC 100.00", format_amount(10000, 'EUR')
    assert_equal "\u00A3 100.00", format_amount(10000, 'GBP')
  end

  test "currency_symbol returns correct symbols" do
    assert_equal "\u20B9", currency_symbol('INR')
    assert_equal "$", currency_symbol('USD')
    assert_equal "\u20AC", currency_symbol('EUR')
    assert_equal "\u00A3", currency_symbol('GBP')
    assert_equal "JPY", currency_symbol('JPY') # Unknown currency returns code
  end

  test "account_type_badge_classes returns correct classes for each type" do
    assert_equal 'bg-blue-100 text-blue-800', account_type_badge_classes('Asset')
    assert_equal 'bg-red-100 text-red-800', account_type_badge_classes('Liability')
    assert_equal 'bg-green-100 text-green-800', account_type_badge_classes('Income')
    assert_equal 'bg-orange-100 text-orange-800', account_type_badge_classes('Expense')
    assert_equal 'bg-purple-100 text-purple-800', account_type_badge_classes('Equity')
    assert_equal 'bg-gray-100 text-gray-800', account_type_badge_classes('Unknown')
  end

  test "account_card_border_classes returns correct border classes" do
    assert_equal 'border-l-blue-500', account_card_border_classes('Asset')
    assert_equal 'border-l-red-500', account_card_border_classes('Liability')
    assert_equal 'border-l-green-500', account_card_border_classes('Income')
    assert_equal 'border-l-orange-500', account_card_border_classes('Expense')
    assert_equal 'border-l-purple-500', account_card_border_classes('Equity')
  end

  test "account_section_header_classes returns correct header classes" do
    assert_includes account_section_header_classes('Asset'), 'bg-blue-50'
    assert_includes account_section_header_classes('Liability'), 'bg-red-50'
    assert_includes account_section_header_classes('Income'), 'bg-green-50'
    assert_includes account_section_header_classes('Expense'), 'bg-orange-50'
    assert_includes account_section_header_classes('Equity'), 'bg-purple-50'
  end

  test "account_type_icon returns HTML safe string" do
    icon = account_type_icon('Asset')
    assert icon.html_safe?
    assert_includes icon, '<svg'
  end

  test "entry_type_badge returns badge HTML" do
    debit_badge = entry_type_badge('debit')
    credit_badge = entry_type_badge('credit')

    assert_includes debit_badge, 'Debit'
    assert_includes debit_badge, 'bg-blue-100'

    assert_includes credit_badge, 'Credit'
    assert_includes credit_badge, 'bg-green-100'
  end
end
