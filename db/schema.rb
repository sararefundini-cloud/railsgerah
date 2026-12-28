# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.0].define(version: 2026_12_28_040000) do
  create_table "applied_operations", primary_key: "operation_id", id: :string, force: :cascade do |t|
    t.string "tenant_id", default: "demo-co", null: false
    t.datetime "applied_at", null: false
    t.string "op", null: false
    t.string "actor_id", null: false
  end

  create_table "audit_events", primary_key: "event_id", id: :string, force: :cascade do |t|
    t.string "operation_id", null: false
    t.string "tenant_id", default: "demo-co", null: false
    t.string "op", null: false
    t.string "actor_id", null: false
    t.string "entity_type", null: false
    t.string "entity_id", null: false
    t.date "effective_date"
    t.datetime "recorded_at", null: false
    t.string "schema_version", null: false
    t.text "before_json"
    t.text "after_json"
    t.text "detail"
    t.index ["entity_type", "entity_id"], name: "idx_audit_entity"
    t.index ["op"], name: "idx_audit_op"
    t.index ["operation_id"], name: "idx_audit_operation_id"
    t.index ["recorded_at"], name: "idx_audit_recorded_at"
    t.index ["tenant_id", "operation_id"], name: "idx_audit_tenant_operation"
    t.index ["tenant_id", "recorded_at"], name: "idx_audit_tenant_recorded"
  end

  create_table "benefit_enrollments", primary_key: "enrollment_id", id: :string, force: :cascade do |t|
    t.string "tenant_id", default: "demo-co", null: false
    t.string "employment_id", null: false
    t.string "person_id", null: false
    t.string "plan_code", null: false
    t.string "coverage_level", null: false
    t.string "status", default: "active", null: false
    t.date "effective_from", null: false
    t.date "effective_to"
    t.datetime "recorded_at", null: false
    t.string "recorded_by"
  end

  create_table "compensations", primary_key: "compensation_id", id: :string, force: :cascade do |t|
    t.string "tenant_id", default: "demo-co", null: false
    t.string "employment_id", null: false
    t.string "person_id", null: false
    t.string "pay_type", null: false
    t.string "rate", null: false
    t.string "currency", default: "USD", null: false
    t.string "frequency", default: "hourly", null: false
    t.date "effective_from", null: false
    t.date "effective_to"
    t.datetime "recorded_at", null: false
    t.string "recorded_by"
    t.index ["person_id"], name: "index_compensations_on_person_id"
    t.index ["tenant_id", "person_id"], name: "index_compensations_on_tenant_id_and_person_id"
  end

  create_table "employments", primary_key: "employment_id", id: :string, force: :cascade do |t|
    t.string "tenant_id", default: "demo-co", null: false
    t.string "person_id", null: false
    t.string "status", null: false
    t.string "employment_type", default: "full_time", null: false
    t.date "hire_date"
    t.date "termination_date"
    t.string "termination_reason_code"
    t.text "notes"
    t.date "effective_from", null: false
    t.date "effective_to"
    t.datetime "recorded_at", null: false
    t.string "recorded_by"
    t.index ["person_id"], name: "index_employments_on_person_id"
    t.index ["tenant_id", "person_id"], name: "index_employments_on_tenant_id_and_person_id"
  end

  create_table "jd_reviews", force: :cascade do |t|
    t.string "tenant_id", null: false
    t.string "jd_id", null: false
    t.string "job_id"
    t.string "role"
    t.integer "jd_version", null: false
    t.string "job_level"
    t.string "status", null: false
    t.string "source_event"
    t.datetime "last_reviewed_at"
    t.string "reviewed_by"
    t.index ["tenant_id", "jd_id", "jd_version", "last_reviewed_at"], name: "idx_jd_reviews_lookup"
    t.index ["tenant_id", "job_id", "jd_version", "last_reviewed_at"], name: "idx_jd_reviews_job"
  end

  create_table "org_units", primary_key: "org_unit_id", id: :string, force: :cascade do |t|
    t.string "tenant_id", default: "demo-co", null: false
    t.string "name", null: false
    t.string "parent_org_unit_id"
    t.string "cost_center_code"
    t.datetime "created_at", null: false
  end

  create_table "pending_commands", primary_key: "operation_id", id: :string, force: :cascade do |t|
    t.string "tenant_id", default: "demo-co", null: false
    t.string "op", null: false
    t.string "actor_id", null: false
    t.string "actor_role", default: "hr_staff", null: false
    t.text "payload_json", null: false
    t.date "effective_from"
    t.datetime "created_at", null: false
    t.string "depends_on"
    t.text "reason"
    t.index ["tenant_id", "depends_on"], name: "idx_pending_tenant_dependency"
  end

  create_table "persons", primary_key: "person_id", id: :string, force: :cascade do |t|
    t.string "tenant_id", default: "demo-co", null: false
    t.string "legal_name", null: false
    t.string "preferred_name"
    t.datetime "created_at", null: false
    t.index ["tenant_id", "person_id"], name: "index_persons_on_tenant_id_and_person_id"
  end

  create_table "placements", primary_key: "placement_id", id: :string, force: :cascade do |t|
    t.string "tenant_id", default: "demo-co", null: false
    t.string "employment_id", null: false
    t.string "person_id", null: false
    t.string "position_id", null: false
    t.string "org_unit_id"
    t.string "reports_to_person_id"
    t.date "effective_from", null: false
    t.date "effective_to"
    t.datetime "recorded_at", null: false
    t.string "recorded_by"
    t.index ["person_id"], name: "index_placements_on_person_id"
    t.index ["tenant_id", "person_id"], name: "index_placements_on_tenant_id_and_person_id"
  end

  create_table "positions", primary_key: "position_id", id: :string, force: :cascade do |t|
    t.string "tenant_id", default: "demo-co", null: false
    t.string "title", null: false
    t.string "job_code"
    t.text "description"
    t.datetime "created_at", null: false
  end

  create_table "role_evolution_versions", force: :cascade do |t|
    t.string "tenant_id", null: false
    t.string "role_key", null: false
    t.string "role"
    t.string "job_id"
    t.integer "version", null: false
    t.string "jd_id", null: false
    t.integer "jd_version", null: false
    t.string "job_level"
    t.string "status", null: false
    t.string "source_event"
    t.datetime "recorded_at", null: false
    t.string "recorded_by", null: false
    t.index ["tenant_id", "role_key", "version"], name: "idx_role_evolution_tenant_role_version", unique: true
  end

  create_table "scheduled_leaves", primary_key: "leave_id", id: :string, force: :cascade do |t|
    t.string "tenant_id", default: "demo-co", null: false
    t.string "person_id", null: false
    t.string "employment_id"
    t.string "leave_type", null: false
    t.date "start_date", null: false
    t.date "end_date", null: false
    t.string "status", default: "scheduled", null: false
    t.datetime "recorded_at", null: false
    t.string "recorded_by"
    t.index ["tenant_id", "person_id"], name: "index_scheduled_leaves_on_tenant_id_and_person_id"
  end

  create_table "work_locations_v2", primary_key: "location_id", id: :string, force: :cascade do |t|
    t.string "tenant_id", default: "demo-co", null: false
    t.string "employment_id", null: false
    t.string "person_id", null: false
    t.string "state", null: false
    t.string "country", default: "US", null: false
    t.string "city"
    t.date "effective_from", null: false
    t.date "effective_to"
    t.datetime "recorded_at", null: false
    t.string "recorded_by"
    t.index ["person_id"], name: "index_work_locations_v2_on_person_id"
    t.index ["tenant_id", "person_id"], name: "index_work_locations_v2_on_tenant_id_and_person_id"
  end

  add_foreign_key "audit_events", "applied_operations", column: "operation_id", primary_key: "operation_id"
  add_foreign_key "employments", "persons", primary_key: "person_id"
end
