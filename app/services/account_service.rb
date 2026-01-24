# frozen_string_literal: true

# Service class for managing Account operations
# Provides a clean interface for account CRUD operations with proper error handling
class AccountService
  class << self
    # List accounts with optional filters
    # @param filters [Hash] optional filters
    # @option filters [String, Integer] :type Account type ID or name (Asset, Liability, etc.)
    # @option filters [Boolean, String] :active Filter by active status
    # @return [Hash] { success: true, accounts: [...] } or { success: false, error: ... }
    def list_accounts(filters = {})
      accounts = Account.includes(:account_type)

      # Filter by type if provided
      if filters[:type].present?
        accounts = apply_type_filter(accounts, filters[:type])
        return { success: false, error: "Invalid account type" } if accounts.nil?
      end

      # Filter by active status if provided
      if filters.key?(:active)
        active = parse_boolean(filters[:active])
        accounts = active ? accounts.active : accounts.inactive
      end

      { success: true, accounts: accounts.order(:name) }
    rescue StandardError => e
      { success: false, error: e.message }
    end

    # Get a single account with its balance
    # @param id [Integer] Account ID
    # @return [Hash] { success: true, account: ..., balance: ... } or { success: false, error: ... }
    def get_account(id)
      return { success: false, error: "Account ID is required" } if id.blank?

      account = Account.includes(:account_type).find_by(id: id)
      return { success: false, error: "Account not found" } unless account

      {
        success: true,
        account: account,
        balance: account.balance,
        formatted_balance: account.formatted_balance
      }
    rescue StandardError => e
      { success: false, error: e.message }
    end

    # Create a new account
    # @param params [Hash] Account attributes
    # @option params [String] :name Account name (required)
    # @option params [String] :description Account description
    # @option params [Integer] :account_type_id Account type ID (required)
    # @option params [String] :currency Currency code (defaults to INR)
    # @option params [Boolean] :is_active Active status (defaults to true)
    # @return [Hash] { success: true, account: ... } or { success: false, errors: ... }
    def create_account(params)
      # Validate required fields
      validation_errors = validate_create_params(params)
      return { success: false, errors: validation_errors } if validation_errors.any?

      # Verify account type exists
      account_type = AccountType.find_by(id: params[:account_type_id])
      return { success: false, errors: ["Account type not found"] } unless account_type

      account = Account.new(permitted_params(params))

      if account.save
        { success: true, account: account }
      else
        { success: false, errors: account.errors.full_messages }
      end
    rescue StandardError => e
      { success: false, errors: [e.message] }
    end

    # Update an existing account
    # @param id [Integer] Account ID
    # @param params [Hash] Account attributes to update
    # @return [Hash] { success: true, account: ... } or { success: false, errors: ... }
    def update_account(id, params)
      return { success: false, errors: ["Account ID is required"] } if id.blank?

      account = Account.find_by(id: id)
      return { success: false, errors: ["Account not found"] } unless account

      # Verify account type exists if being updated
      if params[:account_type_id].present?
        account_type = AccountType.find_by(id: params[:account_type_id])
        return { success: false, errors: ["Account type not found"] } unless account_type
      end

      if account.update(permitted_params(params))
        { success: true, account: account }
      else
        { success: false, errors: account.errors.full_messages }
      end
    rescue StandardError => e
      { success: false, errors: [e.message] }
    end

    # Soft delete an account (set is_active = false)
    # @param id [Integer] Account ID
    # @return [Hash] { success: true, account: ... } or { success: false, error: ... }
    def deactivate_account(id)
      return { success: false, error: "Account ID is required" } if id.blank?

      account = Account.find_by(id: id)
      return { success: false, error: "Account not found" } unless account

      if account.is_active == false
        return { success: false, error: "Account is already inactive" }
      end

      account.deactivate!
      { success: true, account: account }
    rescue StandardError => e
      { success: false, error: e.message }
    end

    # Get the current balance of an account
    # @param id [Integer] Account ID
    # @return [Hash] { success: true, balance: ..., formatted_balance: ... } or { success: false, error: ... }
    def get_account_balance(id)
      return { success: false, error: "Account ID is required" } if id.blank?

      account = Account.includes(:account_type).find_by(id: id)
      return { success: false, error: "Account not found" } unless account

      {
        success: true,
        account_id: account.id,
        account_name: account.name,
        balance: account.balance,
        formatted_balance: account.formatted_balance,
        currency: account.currency
      }
    rescue StandardError => e
      { success: false, error: e.message }
    end

    private

    # Apply type filter to accounts query
    # @param accounts [ActiveRecord::Relation] Accounts query
    # @param type_filter [String, Integer] Type ID or name
    # @return [ActiveRecord::Relation, nil] Filtered query or nil if invalid type
    def apply_type_filter(accounts, type_filter)
      if type_filter.is_a?(Integer) || type_filter.to_s.match?(/\A\d+\z/)
        # Filter by ID
        account_type = AccountType.find_by(id: type_filter.to_i)
        return nil unless account_type

        accounts.where(account_type_id: type_filter.to_i)
      else
        # Filter by name
        type_name = type_filter.to_s.capitalize
        valid_types = [AccountType::ASSET, AccountType::LIABILITY, AccountType::INCOME,
                       AccountType::EXPENSE, AccountType::EQUITY]
        return nil unless valid_types.include?(type_name)

        case type_name
        when AccountType::ASSET then accounts.assets
        when AccountType::LIABILITY then accounts.liabilities
        when AccountType::INCOME then accounts.income
        when AccountType::EXPENSE then accounts.expenses
        when AccountType::EQUITY then accounts.equity
        end
      end
    end

    # Parse boolean from various input types
    # @param value [Boolean, String, Integer] Value to parse
    # @return [Boolean] Parsed boolean value
    def parse_boolean(value)
      return value if value.is_a?(TrueClass) || value.is_a?(FalseClass)

      case value.to_s.downcase
      when "true", "1", "yes"
        true
      else
        false
      end
    end

    # Validate required parameters for create
    # @param params [Hash] Parameters to validate
    # @return [Array<String>] Array of error messages
    def validate_create_params(params)
      errors = []
      errors << "Name is required" if params[:name].blank?
      errors << "Account type is required" if params[:account_type_id].blank?
      errors
    end

    # Extract permitted parameters
    # @param params [Hash] Input parameters
    # @return [Hash] Permitted parameters
    def permitted_params(params)
      {
        name: params[:name],
        description: params[:description],
        account_type_id: params[:account_type_id],
        currency: params[:currency],
        is_active: params[:is_active]
      }.compact
    end
  end
end
