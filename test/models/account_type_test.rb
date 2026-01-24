# frozen_string_literal: true

require "test_helper"

class AccountTypeTest < ActiveSupport::TestCase
  test "validates presence of name" do
    account_type = AccountType.new(normal_balance: "debit")
    assert_not account_type.valid?
    assert_includes account_type.errors[:name], "can't be blank"
  end

  test "validates presence of normal_balance" do
    account_type = AccountType.new(name: "Test")
    assert_not account_type.valid?
    assert_includes account_type.errors[:normal_balance], "can't be blank"
  end

  test "validates normal_balance is debit or credit" do
    account_type = AccountType.new(name: "Test", normal_balance: "invalid")
    assert_not account_type.valid?
    assert_includes account_type.errors[:normal_balance], "is not included in the list"
  end

  test "validates uniqueness of name" do
    AccountType.create!(name: "UniqueType", normal_balance: "debit")
    duplicate = AccountType.new(name: "UniqueType", normal_balance: "credit")
    assert_not duplicate.valid?
    assert_includes duplicate.errors[:name], "has already been taken"
  end

  test "debit_balance? returns true for debit normal_balance" do
    account_type = AccountType.new(normal_balance: "debit")
    assert account_type.debit_balance?
    assert_not account_type.credit_balance?
  end

  test "credit_balance? returns true for credit normal_balance" do
    account_type = AccountType.new(normal_balance: "credit")
    assert account_type.credit_balance?
    assert_not account_type.debit_balance?
  end

  test "debit_types scope returns only debit balance types" do
    asset = account_types(:asset)
    expense = account_types(:expense)
    income = account_types(:income)

    debit_types = AccountType.debit_types
    assert_includes debit_types, asset
    assert_includes debit_types, expense
    assert_not_includes debit_types, income
  end

  test "credit_types scope returns only credit balance types" do
    income = account_types(:income)
    liability = account_types(:liability)
    asset = account_types(:asset)

    credit_types = AccountType.credit_types
    assert_includes credit_types, income
    assert_includes credit_types, liability
    assert_not_includes credit_types, asset
  end
end
