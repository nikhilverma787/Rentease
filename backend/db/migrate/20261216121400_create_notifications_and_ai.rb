class CreateNotificationsAndAi < ActiveRecord::Migration[8.1]
  def change
    create_table :notifications do |t|
      t.references :property, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.string :event_type, null: false
      t.string :title, null: false
      t.text :body, null: false
      t.jsonb :metadata, null: false, default: {}
      t.datetime :read_at
      t.datetime :email_sent_at
      t.string :idempotency_key
      t.timestamps
    end

    add_index :notifications, :idempotency_key, unique: true, where: "idempotency_key IS NOT NULL"
    add_index :notifications, [ :user_id, :read_at ]

    create_table :notification_preferences do |t|
      t.references :user, null: false, foreign_key: true
      t.string :event_type, null: false
      t.boolean :in_app_enabled, null: false, default: true
      t.boolean :email_enabled, null: false, default: true
      t.timestamps
    end

    add_index :notification_preferences, [ :user_id, :event_type ], unique: true

    create_table :ai_usage_records do |t|
      t.references :user, null: false, foreign_key: true
      t.references :property, foreign_key: true
      t.string :provider, null: false
      t.string :model, null: false
      t.string :tool_used
      t.integer :input_chars, null: false, default: 0
      t.integer :output_tokens, null: false, default: 0
      t.string :status, null: false
      t.integer :duration_ms
      t.datetime :created_at, null: false
    end

    add_index :ai_usage_records, [ :user_id, :created_at ]

    create_table :curated_knowledge_entries do |t|
      t.string :slug, null: false
      t.string :category, null: false
      t.string :title, null: false
      t.text :content, null: false
      t.boolean :published, null: false, default: true
      t.timestamps
    end

    add_index :curated_knowledge_entries, :slug, unique: true
  end
end
