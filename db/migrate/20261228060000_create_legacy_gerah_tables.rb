class CreateLegacyGerahTables < ActiveRecord::Migration[8.0]
  def change
    create_table :legacy_employees, id: :string do |t|
      t.string :tenant_id, null: false, default: "demo-co"
      t.string :name, null: false
      t.string :pay_type, null: false
      t.string :rate, null: false
      t.string :termination_date
    end

    create_table :legacy_work_locations do |t|
      t.string :tenant_id, null: false, default: "demo-co"
      t.string :employee_id, null: false
      t.string :state, null: false
      t.string :effective_date, null: false
    end

    create_table :legacy_findings do |t|
      t.string :tenant_id, null: false, default: "demo-co"
      t.string :severity
      t.string :check_id
      t.string :check_name
      t.string :record_type
      t.string :record_id
      t.string :employee_id
      t.string :department
      t.string :detected
      t.string :expected
      t.string :suggested
      t.string :status, null: false, default: "Open"
      t.text :note, null: false, default: ""
    end

    create_table :legacy_events do |t|
      t.string :tenant_id, null: false, default: "demo-co"
      t.string :at, null: false
      t.string :action, null: false
      t.string :entity, null: false
      t.text :detail, null: false
    end

    create_table :legacy_payroll_runs do |t|
      t.string :tenant_id, null: false, default: "demo-co"
      t.string :employee_id, null: false
      t.string :period_start, null: false
      t.string :period_end, null: false
      t.string :hours, null: false
      t.string :gross, null: false
      t.string :deductions, null: false
      t.string :net, null: false
      t.string :status, null: false
      t.string :created_at, null: false
    end

    create_table :legacy_benefit_cases do |t|
      t.string :tenant_id, null: false, default: "demo-co"
      t.string :employee_ref, null: false
      t.string :reason, null: false
      t.text :explanation, null: false
      t.string :plan_name, null: false
      t.text :requested_action, null: false
      t.string :status, null: false, default: "Open"
      t.string :created_at, null: false
      t.string :updated_at, null: false
      t.string :created_by, null: false, default: "legacy-unknown"
    end

    create_table :legacy_benefit_case_events do |t|
      t.integer :case_id, null: false
      t.string :tenant_id, null: false, default: "demo-co"
      t.string :at, null: false
      t.string :previous_status
      t.string :status, null: false
      t.string :reviewer, null: false
      t.text :rationale, null: false
      t.text :authority, null: false
      t.text :evidence_reference, null: false
    end

    create_table :legacy_performance_records do |t|
      t.string :tenant_id, null: false, default: "demo-co"
      t.string :employee_id, null: false
      t.string :kind, null: false
      t.string :occurred_on, null: false
      t.text :summary, null: false
      t.string :author, null: false
      t.string :created_at, null: false
      t.string :acknowledged_at
      t.text :acknowledgment_note
    end

    create_table :legacy_termination_reviews do |t|
      t.string :tenant_id, null: false, default: "demo-co"
      t.string :employee_id, null: false
      t.string :proposed_date, null: false
      t.string :reason, null: false
      t.string :documentation_status, null: false
      t.string :reviewer, null: false
      t.text :note, null: false
      t.string :created_at, null: false
    end

    create_table :legacy_employee_versions do |t|
      t.string :tenant_id, null: false, default: "demo-co"
      t.string :employee_id, null: false
      t.string :effective_date, null: false
      t.string :department, null: false
      t.string :position, null: false
      t.string :manager_id
      t.string :employment_status, null: false
      t.string :pay_rate, null: false
      t.string :changed_by, null: false
      t.string :created_at, null: false
    end

    create_table :legacy_exceptions do |t|
      t.string :tenant_id, null: false, default: "demo-co"
      t.string :kind, null: false
      t.string :source_ref, null: false
      t.text :description, null: false
      t.string :status, null: false, default: "Open"
      t.string :created_by, null: false
      t.string :created_at, null: false
      t.string :updated_at, null: false
    end

    create_table :legacy_exception_events do |t|
      t.integer :exception_id, null: false
      t.string :tenant_id, null: false, default: "demo-co"
      t.string :at, null: false
      t.string :actor, null: false
      t.string :previous_status
      t.string :status, null: false
      t.text :note, null: false
    end

    create_table :legacy_occupation_references, id: false do |t|
      t.string :code, primary_key: true, null: false
      t.string :tenant_id, null: false, default: "demo-co"
      t.string :title, null: false
      t.text :description, null: false
      t.string :source_version, null: false
    end

    create_table :legacy_job_descriptions do |t|
      t.string :tenant_id, null: false, default: "demo-co"
      t.string :occupation_code
      t.string :job_title, null: false
      t.string :department, null: false
      t.string :created_by, null: false
      t.string :created_at, null: false
    end

    create_table :legacy_jd_versions do |t|
      t.integer :job_id, null: false
      t.string :tenant_id, null: false, default: "demo-co"
      t.integer :version, null: false
      t.text :summary, null: false
      t.text :duties, null: false
      t.text :qualifications, null: false
      t.string :status, null: false
      t.string :author, null: false
      t.string :created_at, null: false
      t.string :approved_by
      t.string :approved_at
    end

    create_table :legacy_wage_references do |t|
      t.string :tenant_id, null: false, default: "demo-co"
      t.string :source, null: false
      t.string :source_year, null: false
      t.string :occupation_code, null: false
      t.string :occupation_title, null: false
      t.string :area, null: false
      t.string :wage_type, null: false
      t.string :p10
      t.string :p25
      t.string :median
      t.string :p75
      t.string :p90
      t.string :mean
      t.string :imported_at, null: false
    end

    create_table :legacy_users, id: false do |t|
      t.string :username, primary_key: true, null: false
      t.string :tenant_id, null: false, default: "demo-co"
      t.string :display, null: false
      t.string :role, null: false
      t.string :pw, null: false
    end

    create_table :legacy_sessions, id: false do |t|
      t.string :token_hash, primary_key: true, null: false
      t.string :tenant_id, null: false, default: "demo-co"
      t.string :username, null: false
      t.float :expires, null: false
    end

    create_table :legacy_requests do |t|
      t.string :tenant_id, null: false, default: "demo-co"
      t.string :text, null: false
      t.string :requester, null: false
      t.string :kind
      t.string :employee_id
      t.text :params, null: false
      t.text :problems, null: false
      t.string :status, null: false
      t.string :created_at, null: false
      t.string :decided_by
      t.string :decided_at
    end

    create_table :legacy_request_tasks do |t|
      t.integer :request_id, null: false
      t.string :tenant_id, null: false, default: "demo-co"
      t.string :title, null: false
      t.string :status, null: false, default: "Pending"
    end

    create_table :legacy_pay_jd_checks, id: false do |t|
      t.integer :request_id, primary_key: true, null: false
      t.integer :job_id
      t.integer :version
      t.string :reviewed_by
      t.string :reviewed_at
      t.string :tenant_id, null: false, default: "demo-co"
    end
  end
end
