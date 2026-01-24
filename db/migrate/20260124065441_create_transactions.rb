class CreateTransactions < ActiveRecord::Migration[8.1]
  def change
    create_table :transactions do |t|
      t.date :date, null: false
      t.string :description, null: false
      t.text :notes
      t.json :metadata
      t.string :reference_number

      t.timestamps
    end

    add_index :transactions, :date
    add_index :transactions, :description
  end
end
