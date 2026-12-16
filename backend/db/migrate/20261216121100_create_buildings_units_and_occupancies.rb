class CreateBuildingsUnitsAndOccupancies < ActiveRecord::Migration[8.1]
  def change
    create_table :buildings do |t|
      t.references :property, null: false, foreign_key: true
      t.string :name, null: false
      t.string :code
      t.integer :floors_count
      t.text :description
      t.string :status, null: false, default: "active"
      t.timestamps
    end

    add_index :buildings, [ :property_id, :name ], unique: true
    add_check_constraint :buildings, "status IN ('active', 'inactive', 'archived')", name: "chk_buildings_status"

    create_table :units do |t|
      t.references :property, null: false, foreign_key: true
      t.references :building, foreign_key: true
      t.string :unit_number, null: false
      t.string :unit_type, null: false, default: "flat"
      t.integer :floor
      t.string :occupancy_status, null: false, default: "available"
      t.text :description
      t.jsonb :metadata, null: false, default: {}
      t.timestamps
    end

    add_index :units, "property_id, COALESCE(building_id, 0), unit_number", unique: true, name: "index_units_unique_number_in_scope"
    add_check_constraint :units, "unit_type IN ('house', 'flat', 'apartment', 'room', 'commercial', 'other')", name: "chk_units_type"
    add_check_constraint :units, "occupancy_status IN ('available', 'occupied', 'reserved', 'maintenance', 'inactive')", name: "chk_units_occupancy_status"

    create_table :resident_profiles do |t|
      t.references :user, null: false, foreign_key: true, index: { unique: true }
      t.string :emergency_contact_name
      t.string :emergency_contact_phone
      t.string :occupation
      t.text :permanent_address
      t.text :notes
      t.jsonb :metadata, null: false, default: {}
      t.timestamps
    end

    create_table :occupancies do |t|
      t.references :property, null: false, foreign_key: true
      t.references :unit, null: false, foreign_key: true
      t.references :primary_resident, null: false, foreign_key: { to_table: :users }
      t.string :status, null: false, default: "active"
      t.date :move_in_date, null: false
      t.date :move_out_date
      t.text :move_out_reason
      t.references :transferred_from_occupancy, foreign_key: { to_table: :occupancies }
      t.references :created_by, foreign_key: { to_table: :users }
      t.references :closed_by, foreign_key: { to_table: :users }
      t.timestamps
    end

    add_index :occupancies, :unit_id, unique: true, where: "status = 'active'", name: "index_occupancies_one_active_per_unit"
    add_index :occupancies, [ :property_id, :status ]
    add_check_constraint :occupancies, "status IN ('pending', 'active', 'closed', 'cancelled')", name: "chk_occupancies_status"

    create_table :family_members do |t|
      t.references :property, null: false, foreign_key: true
      t.references :occupancy, null: false, foreign_key: true
      t.references :primary_resident, null: false, foreign_key: { to_table: :users }
      t.string :full_name, null: false
      t.string :relationship, null: false
      t.date :date_of_birth
      t.string :phone
      t.string :email
      t.string :gender
      t.boolean :active, null: false, default: true
      t.jsonb :metadata, null: false, default: {}
      t.timestamps
    end

    add_index :family_members, [ :property_id, :occupancy_id ]
  end
end
