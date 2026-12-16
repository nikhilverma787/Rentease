class CreateBillingAndPayments < ActiveRecord::Migration[8.1]
  def change
    create_table :billings do |t|
      t.references :property, null: false, foreign_key: true
      t.references :occupancy, null: false, foreign_key: true
      t.references :primary_resident, null: false, foreign_key: { to_table: :users }
      t.string :bill_number, null: false
      t.string :billing_period, null: false
      t.date :issue_date
      t.date :due_date, null: false
      t.string :currency, null: false, default: "INR"
      t.bigint :subtotal_paise, null: false, default: 0
      t.bigint :discount_paise, null: false, default: 0
      t.bigint :adjustment_paise, null: false, default: 0
      t.bigint :total_paise, null: false, default: 0
      t.bigint :paid_paise, null: false, default: 0
      t.bigint :outstanding_paise, null: false, default: 0
      t.string :status, null: false, default: "draft"
      t.text :notes
      t.datetime :issued_at
      t.datetime :voided_at
      t.text :void_reason
      t.references :created_by, foreign_key: { to_table: :users }
      t.timestamps
    end

    add_index :billings, [ :property_id, :bill_number ], unique: true
    add_index :billings, [ :property_id, :status ]
    add_check_constraint :billings, "status IN ('draft', 'issued', 'partially_paid', 'paid', 'overdue', 'void')", name: "chk_billings_status"
    add_check_constraint :billings, "subtotal_paise >= 0 AND discount_paise >= 0 AND total_paise >= 0 AND paid_paise >= 0 AND outstanding_paise >= 0", name: "chk_billings_amounts"

    create_table :billing_items do |t|
      t.references :property, null: false, foreign_key: true
      t.references :billing, null: false, foreign_key: true
      t.string :description, null: false
      t.string :category, null: false, default: "other"
      t.integer :quantity, null: false, default: 1
      t.bigint :unit_amount_paise, null: false
      t.bigint :total_paise, null: false
      t.timestamps
    end

    add_check_constraint :billing_items, "quantity > 0 AND unit_amount_paise >= 0 AND total_paise >= 0", name: "chk_billing_items_amounts"

    create_table :billing_adjustments do |t|
      t.references :property, null: false, foreign_key: true
      t.references :billing, null: false, foreign_key: true
      t.bigint :amount_paise, null: false
      t.text :reason, null: false
      t.references :created_by, null: false, foreign_key: { to_table: :users }
      t.timestamps
    end

    create_table :payment_methods do |t|
      t.references :property, null: false, foreign_key: true
      t.string :method_type, null: false
      t.string :display_name, null: false
      t.string :upi_id
      t.string :phone_number
      t.string :account_name
      t.text :instructions
      t.boolean :active, null: false, default: true
      t.timestamps
    end

    add_check_constraint :payment_methods, "method_type IN ('upi', 'bank_transfer', 'cash', 'cheque', 'other')", name: "chk_payment_methods_type"

    create_table :payments do |t|
      t.references :property, null: false, foreign_key: true
      t.references :occupancy, null: false, foreign_key: true
      t.references :billing, null: false, foreign_key: true
      t.references :payment_method, foreign_key: true
      t.references :submitted_by, null: false, foreign_key: { to_table: :users }
      t.bigint :amount_paise, null: false
      t.string :transaction_reference, null: false
      t.date :payment_date, null: false
      t.string :status, null: false, default: "submitted"
      t.text :resident_notes
      t.text :rejection_reason
      t.references :verified_by, foreign_key: { to_table: :users }
      t.datetime :verified_at
      t.references :rejected_by, foreign_key: { to_table: :users }
      t.datetime :rejected_at
      t.timestamps
    end

    add_index :payments, [ :property_id, :status ]
    add_check_constraint :payments, "amount_paise > 0", name: "chk_payments_amount"
    add_check_constraint :payments, "status IN ('submitted', 'under_review', 'verified', 'rejected', 'cancelled')", name: "chk_payments_status"

    create_table :payment_allocations do |t|
      t.references :property, null: false, foreign_key: true
      t.references :payment, null: false, foreign_key: true
      t.references :billing, null: false, foreign_key: true
      t.bigint :amount_paise, null: false
      t.references :allocated_by, null: false, foreign_key: { to_table: :users }
      t.datetime :allocated_at, null: false
      t.timestamps
    end

    add_index :payment_allocations, [ :payment_id, :billing_id ], unique: true
    add_check_constraint :payment_allocations, "amount_paise > 0", name: "chk_payment_allocations_amount"
  end
end
