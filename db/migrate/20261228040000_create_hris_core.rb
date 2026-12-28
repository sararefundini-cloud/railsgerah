class CreateHrisCore < ActiveRecord::Migration[8.0]
  def change
    create_table :persons, primary_key: :person_id, id: :string do |t|
      t.string :tenant_id, null: false, default: "demo-co"
      t.string :legal_name, null: false
      t.string :preferred_name
      t.datetime :created_at, null: false
    end
    add_index :persons, %i[tenant_id person_id]

    create_table :employments, primary_key: :employment_id, id: :string do |t|
      t.string :tenant_id, null: false, default: "demo-co"
      t.string :person_id, null: false
      t.string :status, null: false
      t.string :employment_type, null: false, default: "full_time"
      t.date :hire_date
      t.date :termination_date
      t.string :termination_reason_code
      t.text :notes
      t.date :effective_from, null: false
      t.date :effective_to
      t.datetime :recorded_at, null: false
      t.string :recorded_by
    end
    add_index :employments, :person_id
    add_index :employments, %i[tenant_id person_id]
    add_foreign_key :employments, :persons, column: :person_id, primary_key: :person_id

    create_table :positions, primary_key: :position_id, id: :string do |t|
      t.string :tenant_id, null: false, default: "demo-co"
      t.string :title, null: false
      t.string :job_code
      t.text :description
      t.datetime :created_at, null: false
    end

    create_table :org_units, primary_key: :org_unit_id, id: :string do |t|
      t.string :tenant_id, null: false, default: "demo-co"
      t.string :name, null: false
      t.string :parent_org_unit_id
      t.string :cost_center_code
      t.datetime :created_at, null: false
    end

    create_table :placements, primary_key: :placement_id, id: :string do |t|
      t.string :tenant_id, null: false, default: "demo-co"
      t.string :employment_id, null: false
      t.string :person_id, null: false
      t.string :position_id, null: false
      t.string :org_unit_id
      t.string :reports_to_person_id
      t.date :effective_from, null: false
      t.date :effective_to
      t.datetime :recorded_at, null: false
      t.string :recorded_by
    end
    add_index :placements, :person_id
    add_index :placements, %i[tenant_id person_id]

    create_table :compensations, primary_key: :compensation_id, id: :string do |t|
      t.string :tenant_id, null: false, default: "demo-co"
      t.string :employment_id, null: false
      t.string :person_id, null: false
      t.string :pay_type, null: false
      t.string :rate, null: false
      t.string :currency, null: false, default: "USD"
      t.string :frequency, null: false, default: "hourly"
      t.date :effective_from, null: false
      t.date :effective_to
      t.datetime :recorded_at, null: false
      t.string :recorded_by
    end
    add_index :compensations, :person_id
    add_index :compensations, %i[tenant_id person_id]

    create_table :work_locations_v2, primary_key: :location_id, id: :string do |t|
      t.string :tenant_id, null: false, default: "demo-co"
      t.string :employment_id, null: false
      t.string :person_id, null: false
      t.string :state, null: false
      t.string :country, null: false, default: "US"
      t.string :city
      t.date :effective_from, null: false
      t.date :effective_to
      t.datetime :recorded_at, null: false
      t.string :recorded_by
    end
    add_index :work_locations_v2, :person_id
    add_index :work_locations_v2, %i[tenant_id person_id]

    create_table :benefit_enrollments, primary_key: :enrollment_id, id: :string do |t|
      t.string :tenant_id, null: false, default: "demo-co"
      t.string :employment_id, null: false
      t.string :person_id, null: false
      t.string :plan_code, null: false
      t.string :coverage_level, null: false
      t.string :status, null: false, default: "active"
      t.date :effective_from, null: false
      t.date :effective_to
      t.datetime :recorded_at, null: false
      t.string :recorded_by
    end

    create_table :scheduled_leaves, primary_key: :leave_id, id: :string do |t|
      t.string :tenant_id, null: false, default: "demo-co"
      t.string :person_id, null: false
      t.string :employment_id
      t.string :leave_type, null: false
      t.date :start_date, null: false
      t.date :end_date, null: false
      t.string :status, null: false, default: "scheduled"
      t.datetime :recorded_at, null: false
      t.string :recorded_by
    end
    add_index :scheduled_leaves, %i[tenant_id person_id]

    create_table :jd_reviews, primary_key: :review_id, id: :integer do |t|
      t.string :tenant_id, null: false
      t.string :jd_id, null: false
      t.string :job_id
      t.string :role
      t.integer :jd_version, null: false
      t.string :job_level
      t.string :status, null: false
      t.string :source_event
      t.datetime :last_reviewed_at
      t.string :reviewed_by
    end
    add_index :jd_reviews, %i[tenant_id jd_id jd_version last_reviewed_at], name: "idx_jd_reviews_lookup"
    add_index :jd_reviews, %i[tenant_id job_id jd_version last_reviewed_at], name: "idx_jd_reviews_job"

    create_table :role_evolution_versions, primary_key: :evolution_id, id: :integer do |t|
      t.string :tenant_id, null: false
      t.string :role_key, null: false
      t.string :role
      t.string :job_id
      t.integer :version, null: false
      t.string :jd_id, null: false
      t.integer :jd_version, null: false
      t.string :job_level
      t.string :status, null: false
      t.string :source_event
      t.datetime :recorded_at, null: false
      t.string :recorded_by, null: false
    end
    add_index :role_evolution_versions, %i[tenant_id role_key version], unique: true,
      name: "idx_role_evolution_tenant_role_version"

    create_table :applied_operations, primary_key: :operation_id, id: :string do |t|
      t.string :tenant_id, null: false, default: "demo-co"
      t.datetime :applied_at, null: false
      t.string :op, null: false
      t.string :actor_id, null: false
    end

    create_table :audit_events, primary_key: :event_id, id: :string do |t|
      t.string :operation_id, null: false
      t.string :tenant_id, null: false, default: "demo-co"
      t.string :op, null: false
      t.string :actor_id, null: false
      t.string :entity_type, null: false
      t.string :entity_id, null: false
      t.date :effective_date
      t.datetime :recorded_at, null: false
      t.string :schema_version, null: false
      t.text :before_json
      t.text :after_json
      t.text :detail
    end
    add_index :audit_events, :operation_id, name: "idx_audit_operation_id"
    add_index :audit_events, %i[entity_type entity_id], name: "idx_audit_entity"
    add_index :audit_events, :recorded_at, name: "idx_audit_recorded_at"
    add_index :audit_events, :op, name: "idx_audit_op"
    add_index :audit_events, %i[tenant_id operation_id], name: "idx_audit_tenant_operation"
    add_index :audit_events, %i[tenant_id recorded_at], name: "idx_audit_tenant_recorded"
    add_foreign_key :audit_events, :applied_operations, column: :operation_id, primary_key: :operation_id

    create_table :pending_commands, primary_key: :operation_id, id: :string do |t|
      t.string :tenant_id, null: false, default: "demo-co"
      t.string :op, null: false
      t.string :actor_id, null: false
      t.string :actor_role, null: false, default: "hr_staff"
      t.text :payload_json, null: false
      t.date :effective_from
      t.datetime :created_at, null: false
      t.string :depends_on
      t.text :reason
    end
    add_index :pending_commands, %i[tenant_id depends_on], name: "idx_pending_tenant_dependency"

    reversible do |direction|
      direction.up do
        if connection.adapter_name == "SQLite"
          execute <<~SQL
            CREATE TRIGGER audit_events_no_update
            BEFORE UPDATE ON audit_events
            BEGIN
              SELECT RAISE(ABORT, 'audit_events is append-only: UPDATE forbidden');
            END;
          SQL
          execute <<~SQL
            CREATE TRIGGER audit_events_no_delete
            BEFORE DELETE ON audit_events
            BEGIN
              SELECT RAISE(ABORT, 'audit_events is append-only: DELETE forbidden');
            END;
          SQL
          execute <<~SQL
            CREATE TRIGGER applied_operations_no_update
            BEFORE UPDATE ON applied_operations
            BEGIN
              SELECT RAISE(ABORT, 'applied_operations is append-only: UPDATE forbidden');
            END;
          SQL
          execute <<~SQL
            CREATE TRIGGER applied_operations_no_delete
            BEFORE DELETE ON applied_operations
            BEGIN
              SELECT RAISE(ABORT, 'applied_operations is append-only: DELETE forbidden');
            END;
          SQL
        end
      end

      direction.down do
        if connection.adapter_name == "SQLite"
          execute "DROP TRIGGER IF EXISTS audit_events_no_update"
          execute "DROP TRIGGER IF EXISTS audit_events_no_delete"
          execute "DROP TRIGGER IF EXISTS applied_operations_no_update"
          execute "DROP TRIGGER IF EXISTS applied_operations_no_delete"
        end
      end
    end
  end
end
