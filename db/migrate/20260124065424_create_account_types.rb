class CreateAccountTypes < ActiveRecord::Migration[8.1]
  def change
    create_table :account_types do |t|
      t.string :name, null: false
      t.string :normal_balance, null: false  # 'debit' or 'credit'
      t.string :classification  # for reporting grouping

      t.timestamps
    end

    add_index :account_types, :name, unique: true
  end
end
