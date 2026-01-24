# frozen_string_literal: true

class AccountsController < ApplicationController
  before_action :set_account, only: %i[show edit update destroy]
  before_action :set_account_types, only: %i[new edit create update]

  # GET /accounts
  # List all accounts grouped by type
  def index
    @accounts_by_type = {}
    account_type_order = %w[Asset Liability Income Expense Equity]

    account_type_order.each do |type_name|
      result = AccountService.list_accounts(type: type_name, active: true)
      @accounts_by_type[type_name] = result[:accounts] if result[:success] && result[:accounts].any?
    end

    # Also include inactive accounts if requested
    @show_inactive = params[:show_inactive] == 'true'
    if @show_inactive
      result = AccountService.list_accounts(active: false)
      @inactive_accounts = result[:success] ? result[:accounts] : []
    end
  end

  # GET /accounts/:id
  # Show account details with transaction history
  def show
    @balance = @account.balance
    @formatted_balance = @account.formatted_balance

    # Get recent transaction entries for this account
    @entries = @account.transaction_entries
                       .includes(txn: :entries)
                       .joins(:txn)
                       .order('transactions.date DESC, transactions.created_at DESC')
                       .limit(20)
  end

  # GET /accounts/new
  # New account form
  def new
    @account = Account.new(currency: 'INR', is_active: true)
  end

  # GET /accounts/:id/edit
  # Edit account form
  def edit
  end

  # POST /accounts
  # Create new account
  def create
    result = AccountService.create_account(account_params)

    if result[:success]
      redirect_to result[:account], notice: 'Account was successfully created.'
    else
      @account = Account.new(account_params)
      flash.now[:alert] = result[:errors].join(', ')
      render :new, status: :unprocessable_entity
    end
  end

  # PATCH/PUT /accounts/:id
  # Update account
  def update
    result = AccountService.update_account(@account.id, account_params)

    if result[:success]
      redirect_to result[:account], notice: 'Account was successfully updated.'
    else
      flash.now[:alert] = result[:errors].join(', ')
      render :edit, status: :unprocessable_entity
    end
  end

  # DELETE /accounts/:id
  # Soft delete (deactivate) account
  def destroy
    result = AccountService.deactivate_account(@account.id)

    if result[:success]
      redirect_to accounts_path, notice: 'Account was successfully deactivated.'
    else
      redirect_to accounts_path, alert: result[:error]
    end
  end

  private

  # Set account for show, edit, update, destroy actions
  def set_account
    @account = Account.includes(:account_type).find(params[:id])
  rescue ActiveRecord::RecordNotFound
    redirect_to accounts_path, alert: 'Account not found.'
  end

  # Set account types for forms
  def set_account_types
    @account_types = AccountType.order(:name)
  end

  # Permitted account parameters
  def account_params
    params.require(:account).permit(:name, :description, :account_type_id, :currency, :is_active)
  end
end
