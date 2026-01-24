class CreateAccounts < ActiveRecord::Migration[8.1]
  def change
    create_table :accounts do |t|
      t.references :account_type, null: false, foreign_key: true
      t.string :name, null: false
      t.text :description
      t.string :currency, default: 'INR', null: false
      t.boolean :is_active, default: true, null: false

      t.timestamps
    end

    add_index :accounts, :name
    add_index :accounts, :is_active
  end
end
