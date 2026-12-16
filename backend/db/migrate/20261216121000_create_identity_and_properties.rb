class CreateIdentityAndProperties < ActiveRecord::Migration[8.1]
  def change
    create_table :users do |t|
      t.string :email, null: false
      t.string :full_name, null: false
      t.string :phone
      t.string :password_digest, null: false
      t.string :role, null: false
      t.string :status, null: false, default: "pending_activation"
      t.string :password_reset_token_digest
      t.datetime :password_reset_sent_at
      t.datetime :last_login_at
      t.timestamps
    end

    add_index :users, "LOWER(email)", unique: true, name: "index_users_on_lower_email"
    add_index :users, :password_reset_token_digest, unique: true, where: "password_reset_token_digest IS NOT NULL"
    add_check_constraint :users, "role IN ('super_admin', 'property_admin', 'primary_resident')", name: "chk_users_role"
    add_check_constraint :users, "status IN ('pending_activation', 'active', 'suspended', 'deactivated')", name: "chk_users_status"

    create_table :properties do |t|
      t.string :name, null: false
      t.string :code, null: false
      t.string :property_type, null: false, default: "apartment_complex"
      t.string :address_line_1
      t.string :address_line_2
      t.string :city
      t.string :state
      t.string :postal_code
      t.string :country, null: false, default: "India"
      t.string :status, null: false, default: "active"
      t.jsonb :settings, null: false, default: {}
      t.references :created_by, foreign_key: { to_table: :users }
      t.timestamps
    end

    add_index :properties, :code, unique: true
    add_check_constraint :properties, "property_type IN ('apartment_complex', 'independent_houses', 'mixed', 'pg_hostel')", name: "chk_properties_type"
    add_check_constraint :properties, "status IN ('active', 'inactive', 'archived')", name: "chk_properties_status"

    create_table :property_admins do |t|
      t.references :user, null: false, foreign_key: true
      t.references :property, null: false, foreign_key: true
      t.references :assigned_by, foreign_key: { to_table: :users }
      t.boolean :active, null: false, default: true
      t.datetime :assigned_at, null: false
      t.datetime :revoked_at
      t.timestamps
    end

    add_index :property_admins, [ :property_id, :user_id ], unique: true, where: "active = true", name: "index_active_property_admins_unique"

    create_table :invitations do |t|
      t.references :user, null: false, foreign_key: true
      t.references :invited_by, foreign_key: { to_table: :users }
      t.references :property, foreign_key: true
      t.string :token_digest, null: false
      t.datetime :expires_at, null: false
      t.datetime :accepted_at
      t.datetime :revoked_at
      t.timestamps
    end

    add_index :invitations, :token_digest, unique: true

    create_table :audit_logs do |t|
      t.references :actor, foreign_key: { to_table: :users }
      t.string :actor_role
      t.references :property, foreign_key: true
      t.string :action, null: false
      t.string :resource_type, null: false
      t.bigint :resource_id
      t.string :request_id
      t.string :ip_address
      t.jsonb :metadata, null: false, default: {}
      t.datetime :created_at, null: false
    end

    add_index :audit_logs, [ :property_id, :created_at ]
    add_index :audit_logs, [ :resource_type, :resource_id ]
    add_index :audit_logs, :action

    create_table :platform_settings do |t|
      t.string :key, null: false
      t.jsonb :value, null: false, default: {}
      t.references :updated_by, foreign_key: { to_table: :users }
      t.timestamps
    end

    add_index :platform_settings, :key, unique: true
  end
end
