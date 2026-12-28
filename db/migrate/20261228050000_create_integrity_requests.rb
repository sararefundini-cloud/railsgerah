class CreateIntegrityRequests < ActiveRecord::Migration[8.0]
  def change
    create_table :integrity_requests do |t|
      t.string :operation_id, null: false
      t.string :tenant_id, null: false
      t.string :op, null: false
      t.string :actor_id, null: false
      t.string :actor_role, null: false
      t.text :payload_json, null: false
      t.date :effective_from
      t.string :status, null: false
      t.text :preflight_status
      t.text :preflight_error_json
      t.string :reviewer_id
      t.string :reviewer_role
      t.text :override_reason
      t.datetime :reviewed_at
      t.timestamps
    end
    add_index :integrity_requests, :operation_id, unique: true
    add_index :integrity_requests, %i[tenant_id status]

    create_table :integrity_audit_events do |t|
      t.string :event_id, null: false
      t.string :operation_id
      t.string :tenant_id, null: false
      t.string :actor_id, null: false
      t.string :action, null: false
      t.text :detail, null: false
      t.datetime :recorded_at, null: false
    end
    add_index :integrity_audit_events, :event_id, unique: true
    add_index :integrity_audit_events, :operation_id
    add_index :integrity_audit_events, %i[tenant_id recorded_at]

    reversible do |direction|
      direction.up do
        if connection.adapter_name == "SQLite"
          execute <<~SQL
            CREATE TRIGGER integrity_audit_events_no_update
            BEFORE UPDATE ON integrity_audit_events
            BEGIN
              SELECT RAISE(ABORT, 'integrity_audit_events is append-only: UPDATE forbidden');
            END;
          SQL
          execute <<~SQL
            CREATE TRIGGER integrity_audit_events_no_delete
            BEFORE DELETE ON integrity_audit_events
            BEGIN
              SELECT RAISE(ABORT, 'integrity_audit_events is append-only: DELETE forbidden');
            END;
          SQL
        end
      end

      direction.down do
        if connection.adapter_name == "SQLite"
          execute "DROP TRIGGER IF EXISTS integrity_audit_events_no_update"
          execute "DROP TRIGGER IF EXISTS integrity_audit_events_no_delete"
        end
      end
    end
  end
end
