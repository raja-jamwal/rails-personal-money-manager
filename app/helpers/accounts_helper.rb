# frozen_string_literal: true

module AccountsHelper
  # Format amount from paise to rupees with currency symbol
  # @param amount_in_paise [Integer] Amount in paise (smallest currency unit)
  # @param currency [String] Currency code (default: INR)
  # @return [String] Formatted amount string
  def format_amount(amount_in_paise, currency = 'INR')
    amount = amount_in_paise / 100.0
    sign = amount.negative? ? '-' : ''
    "#{sign}#{currency_symbol(currency)} #{format('%.2f', amount.abs)}"
  end

  # Get currency symbol for a currency code
  # @param currency [String] Currency code
  # @return [String] Currency symbol
  def currency_symbol(currency)
    case currency.to_s.upcase
    when 'INR' then "\u20B9" # Rupee sign
    when 'USD' then '$'
    when 'EUR' then "\u20AC"
    when 'GBP' then "\u00A3"
    else currency.to_s.upcase
    end
  end

  # Get color classes for account type badge
  # @param account_type_name [String] Account type name
  # @return [String] Tailwind CSS classes
  def account_type_badge_classes(account_type_name)
    case account_type_name
    when 'Asset'
      'bg-blue-100 text-blue-800'
    when 'Liability'
      'bg-red-100 text-red-800'
    when 'Income'
      'bg-green-100 text-green-800'
    when 'Expense'
      'bg-orange-100 text-orange-800'
    when 'Equity'
      'bg-purple-100 text-purple-800'
    else
      'bg-gray-100 text-gray-800'
    end
  end

  # Get card border color classes for account type
  # @param account_type_name [String] Account type name
  # @return [String] Tailwind CSS classes
  def account_card_border_classes(account_type_name)
    case account_type_name
    when 'Asset'
      'border-l-blue-500'
    when 'Liability'
      'border-l-red-500'
    when 'Income'
      'border-l-green-500'
    when 'Expense'
      'border-l-orange-500'
    when 'Equity'
      'border-l-purple-500'
    else
      'border-l-gray-500'
    end
  end

  # Get header background color for account type section
  # @param account_type_name [String] Account type name
  # @return [String] Tailwind CSS classes
  def account_section_header_classes(account_type_name)
    case account_type_name
    when 'Asset'
      'bg-blue-50 text-blue-900 border-blue-200'
    when 'Liability'
      'bg-red-50 text-red-900 border-red-200'
    when 'Income'
      'bg-green-50 text-green-900 border-green-200'
    when 'Expense'
      'bg-orange-50 text-orange-900 border-orange-200'
    when 'Equity'
      'bg-purple-50 text-purple-900 border-purple-200'
    else
      'bg-gray-50 text-gray-900 border-gray-200'
    end
  end

  # Get icon for account type
  # @param account_type_name [String] Account type name
  # @return [String] SVG icon
  def account_type_icon(account_type_name)
    case account_type_name
    when 'Asset'
      '<svg class="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M3 10h18M7 15h1m4 0h1m-7 4h12a3 3 0 003-3V8a3 3 0 00-3-3H6a3 3 0 00-3 3v8a3 3 0 003 3z"></path></svg>'.html_safe
    when 'Liability'
      '<svg class="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M17 9V7a2 2 0 00-2-2H5a2 2 0 00-2 2v6a2 2 0 002 2h2m2 4h10a2 2 0 002-2v-6a2 2 0 00-2-2H9a2 2 0 00-2 2v6a2 2 0 002 2zm7-5a2 2 0 11-4 0 2 2 0 014 0z"></path></svg>'.html_safe
    when 'Income'
      '<svg class="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M12 8c-1.657 0-3 .895-3 2s1.343 2 3 2 3 .895 3 2-1.343 2-3 2m0-8c1.11 0 2.08.402 2.599 1M12 8V7m0 1v8m0 0v1m0-1c-1.11 0-2.08-.402-2.599-1M21 12a9 9 0 11-18 0 9 9 0 0118 0z"></path></svg>'.html_safe
    when 'Expense'
      '<svg class="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M3 3h2l.4 2M7 13h10l4-8H5.4M7 13L5.4 5M7 13l-2.293 2.293c-.63.63-.184 1.707.707 1.707H17m0 0a2 2 0 100 4 2 2 0 000-4zm-8 2a2 2 0 11-4 0 2 2 0 014 0z"></path></svg>'.html_safe
    when 'Equity'
      '<svg class="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M9 19v-6a2 2 0 00-2-2H5a2 2 0 00-2 2v6a2 2 0 002 2h2a2 2 0 002-2zm0 0V9a2 2 0 012-2h2a2 2 0 012 2v10m-6 0a2 2 0 002 2h2a2 2 0 002-2m0 0V5a2 2 0 012-2h2a2 2 0 012 2v14a2 2 0 01-2 2h-2a2 2 0 01-2-2z"></path></svg>'.html_safe
    else
      '<svg class="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M4 7v10c0 2.21 3.582 4 8 4s8-1.79 8-4V7M4 7c0 2.21 3.582 4 8 4s8-1.79 8-4M4 7c0-2.21 3.582-4 8-4s8 1.79 8 4"></path></svg>'.html_safe
    end
  end

  # Format balance with color based on positive/negative
  # @param amount_in_paise [Integer] Amount in paise
  # @param currency [String] Currency code
  # @return [String] HTML safe formatted amount with color classes
  def colored_balance(amount_in_paise, currency = 'INR')
    formatted = format_amount(amount_in_paise, currency)
    color_class = amount_in_paise.negative? ? 'text-red-600' : 'text-green-600'
    content_tag(:span, formatted, class: color_class)
  end

  # Format entry type badge
  # @param entry_type [String] 'debit' or 'credit'
  # @return [String] HTML safe badge
  def entry_type_badge(entry_type)
    classes = entry_type == 'debit' ? 'bg-blue-100 text-blue-800' : 'bg-green-100 text-green-800'
    content_tag(:span, entry_type.capitalize, class: "px-2 py-1 text-xs font-medium rounded #{classes}")
  end
end
