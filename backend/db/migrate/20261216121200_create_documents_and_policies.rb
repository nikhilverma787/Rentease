class CreateDocumentsAndPolicies < ActiveRecord::Migration[8.1]
  def change
    create_table :document_requirements do |t|
      t.references :property, null: false, foreign_key: true
      t.string :name, null: false
      t.text :description
      t.string :target_type, null: false
      t.boolean :required, null: false, default: true
      t.boolean :review_required, null: false, default: true
      t.date :deadline
      t.integer :renewal_interval_days
      t.jsonb :allowed_formats, null: false, default: %w[pdf jpg jpeg png]
      t.bigint :max_file_size_bytes, null: false, default: 5_242_880
      t.jsonb :applicable_unit_types, null: false, default: []
      t.jsonb :applicable_unit_ids, null: false, default: []
      t.string :applicable_occupancy_status, null: false, default: "active"
      t.string :status, null: false, default: "active"
      t.references :created_by, foreign_key: { to_table: :users }
      t.timestamps
    end

    add_check_constraint :document_requirements, "target_type IN ('primary_resident', 'family_member', 'household')", name: "chk_doc_reqs_target_type"
    add_check_constraint :document_requirements, "status IN ('active', 'inactive', 'archived')", name: "chk_doc_reqs_status"
    add_check_constraint :document_requirements, "max_file_size_bytes > 0", name: "chk_doc_reqs_max_size"

    create_table :document_requests do |t|
      t.references :property, null: false, foreign_key: true
      t.references :document_requirement, null: false, foreign_key: true
      t.references :occupancy, null: false, foreign_key: true
      t.string :target_type, null: false
      t.references :target_user, foreign_key: { to_table: :users }
      t.references :target_family_member, foreign_key: { to_table: :family_members }
      t.string :status, null: false, default: "pending"
      t.date :due_date
      t.date :expires_at
      t.text :waived_reason
      t.timestamps
    end

    add_index :document_requests,
      "document_requirement_id, occupancy_id, target_type, COALESCE(target_user_id, 0), COALESCE(target_family_member_id, 0)",
      unique: true,
      name: "index_doc_requests_unique_target"
    add_check_constraint :document_requests, "target_type IN ('primary_resident', 'family_member', 'household')", name: "chk_doc_requests_target_type"
    add_check_constraint :document_requests,
      "status IN ('pending', 'submitted', 'under_review', 'approved', 'rejected', 'resubmission_required', 'expired', 'waived')",
      name: "chk_doc_requests_status"

    create_table :document_submissions do |t|
      t.references :property, null: false, foreign_key: true
      t.references :document_request, null: false, foreign_key: true
      t.references :uploaded_by, null: false, foreign_key: { to_table: :users }
      t.integer :version_number, null: false
      t.string :status, null: false, default: "submitted"
      t.string :original_filename, null: false
      t.string :content_type, null: false
      t.bigint :byte_size, null: false
      t.text :notes
      t.datetime :submitted_at, null: false
      t.timestamps
    end

    add_index :document_submissions, [ :document_request_id, :version_number ], unique: true, name: "index_doc_submissions_version_unique"
    add_check_constraint :document_submissions,
      "status IN ('submitted', 'under_review', 'approved', 'rejected', 'resubmission_required')",
      name: "chk_doc_submissions_status"

    create_table :document_reviews do |t|
      t.references :property, null: false, foreign_key: true
      t.references :document_submission, null: false, foreign_key: true
      t.references :reviewer, null: false, foreign_key: { to_table: :users }
      t.string :decision, null: false
      t.text :reason
      t.datetime :reviewed_at, null: false
      t.timestamps
    end

    add_check_constraint :document_reviews, "decision IN ('approved', 'rejected', 'resubmission_required')", name: "chk_doc_reviews_decision"

    create_table :policies do |t|
      t.references :property, null: false, foreign_key: true
      t.string :title, null: false
      t.string :category, null: false, default: "general"
      t.string :status, null: false, default: "draft"
      t.boolean :requires_acknowledgement, null: false, default: true
      t.bigint :current_version_id
      t.references :created_by, foreign_key: { to_table: :users }
      t.timestamps
    end

    add_check_constraint :policies, "status IN ('draft', 'published', 'archived')", name: "chk_policies_status"

    create_table :policy_versions do |t|
      t.references :property, null: false, foreign_key: true
      t.references :policy, null: false, foreign_key: true
      t.integer :version_number, null: false
      t.string :title, null: false
      t.text :body, null: false
      t.date :effective_date, null: false
      t.datetime :published_at
      t.references :published_by, foreign_key: { to_table: :users }
      t.timestamps
    end

    add_index :policy_versions, [ :policy_id, :version_number ], unique: true
    add_foreign_key :policies, :policy_versions, column: :current_version_id

    create_table :policy_acknowledgements do |t|
      t.references :property, null: false, foreign_key: true
      t.references :policy_version, null: false, foreign_key: true
      t.references :occupancy, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.datetime :acknowledged_at, null: false
      t.string :ip_address
      t.timestamps
    end

    add_index :policy_acknowledgements, [ :policy_version_id, :occupancy_id, :user_id ], unique: true, name: "index_policy_acks_unique"
  end
end
