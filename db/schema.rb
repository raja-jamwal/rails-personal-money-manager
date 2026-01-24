# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_01_24_065456) do
  create_table "account_types", force: :cascade do |t|
    t.string "classification"
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.string "normal_balance", null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_account_types_on_name", unique: true
  end

  create_table "accounts", force: :cascade do |t|
    t.integer "account_type_id", null: false
    t.datetime "created_at", null: false
    t.string "currency", default: "INR", null: false
    t.text "description"
    t.boolean "is_active", default: true, null: false
    t.string "name", null: false
    t.datetime "updated_at", null: false
    t.index ["account_type_id"], name: "index_accounts_on_account_type_id"
    t.index ["is_active"], name: "index_accounts_on_is_active"
    t.index ["name"], name: "index_accounts_on_name"
  end

  create_table "transaction_entries", force: :cascade do |t|
    t.integer "account_id", null: false
    t.integer "amount", null: false
    t.datetime "created_at", null: false
    t.string "entry_type", null: false
    t.integer "txn_id", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_transaction_entries_on_account_id"
    t.index ["entry_type"], name: "index_transaction_entries_on_entry_type"
    t.index ["txn_id", "account_id"], name: "index_transaction_entries_on_txn_id_and_account_id"
    t.index ["txn_id"], name: "index_transaction_entries_on_txn_id"
  end

  create_table "transactions", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.date "date", null: false
    t.string "description", null: false
    t.json "metadata"
    t.text "notes"
    t.string "reference_number"
    t.datetime "updated_at", null: false
    t.index ["date"], name: "index_transactions_on_date"
    t.index ["description"], name: "index_transactions_on_description"
  end

  add_foreign_key "accounts", "account_types"
  add_foreign_key "transaction_entries", "accounts"
  add_foreign_key "transaction_entries", "transactions", column: "txn_id"
end
