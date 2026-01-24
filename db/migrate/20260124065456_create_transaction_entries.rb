class CreateTransactionEntries < ActiveRecord::Migration[8.1]
  def change
    create_table :transaction_entries do |t|
      t.references :txn, null: false, foreign_key: { to_table: :transactions }
      t.references :account, null: false, foreign_key: true
      t.integer :amount, null: false  # in paise (smallest unit)
      t.string :entry_type, null: false  # 'debit' or 'credit'

      t.timestamps
    end

    add_index :transaction_entries, :entry_type
    add_index :transaction_entries, [:txn_id, :account_id]
  end
end
