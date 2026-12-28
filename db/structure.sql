CREATE TABLE "schema_migrations" ("version" varchar NOT NULL PRIMARY KEY);
CREATE TABLE "ar_internal_metadata" ("key" varchar NOT NULL PRIMARY KEY, "value" varchar, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL);
CREATE TABLE "persons" ("person_id" varchar NOT NULL PRIMARY KEY, "tenant_id" varchar DEFAULT 'demo-co' NOT NULL, "legal_name" varchar NOT NULL, "preferred_name" varchar, "created_at" datetime(6) NOT NULL, "person_key" varchar /*application='Railsgerah'*/);
CREATE INDEX "index_persons_on_tenant_id_and_person_id" ON "persons" ("tenant_id", "person_id") /*application='Railsgerah'*/;
CREATE TABLE "employments" ("employment_id" varchar NOT NULL PRIMARY KEY, "tenant_id" varchar DEFAULT 'demo-co' NOT NULL, "person_id" varchar NOT NULL, "status" varchar NOT NULL, "employment_type" varchar DEFAULT 'full_time' NOT NULL, "hire_date" date, "termination_date" date, "termination_reason_code" varchar, "notes" text, "effective_from" date NOT NULL, "effective_to" date, "recorded_at" datetime(6) NOT NULL, "recorded_by" varchar, CONSTRAINT "fk_rails_4065f5ffb5"
FOREIGN KEY ("person_id")
  REFERENCES "persons" ("person_id")
);
CREATE INDEX "index_employments_on_person_id" ON "employments" ("person_id") /*application='Railsgerah'*/;
CREATE INDEX "index_employments_on_tenant_id_and_person_id" ON "employments" ("tenant_id", "person_id") /*application='Railsgerah'*/;
CREATE TABLE "positions" ("position_id" varchar NOT NULL PRIMARY KEY, "tenant_id" varchar DEFAULT 'demo-co' NOT NULL, "title" varchar NOT NULL, "job_code" varchar, "description" text, "created_at" datetime(6) NOT NULL);
CREATE TABLE "org_units" ("org_unit_id" varchar NOT NULL PRIMARY KEY, "tenant_id" varchar DEFAULT 'demo-co' NOT NULL, "name" varchar NOT NULL, "parent_org_unit_id" varchar, "cost_center_code" varchar, "created_at" datetime(6) NOT NULL);
CREATE TABLE "placements" ("placement_id" varchar NOT NULL PRIMARY KEY, "tenant_id" varchar DEFAULT 'demo-co' NOT NULL, "employment_id" varchar NOT NULL, "person_id" varchar NOT NULL, "position_id" varchar NOT NULL, "org_unit_id" varchar, "reports_to_person_id" varchar, "effective_from" date NOT NULL, "effective_to" date, "recorded_at" datetime(6) NOT NULL, "recorded_by" varchar);
CREATE INDEX "index_placements_on_person_id" ON "placements" ("person_id") /*application='Railsgerah'*/;
CREATE INDEX "index_placements_on_tenant_id_and_person_id" ON "placements" ("tenant_id", "person_id") /*application='Railsgerah'*/;
CREATE TABLE "compensations" ("compensation_id" varchar NOT NULL PRIMARY KEY, "tenant_id" varchar DEFAULT 'demo-co' NOT NULL, "employment_id" varchar NOT NULL, "person_id" varchar NOT NULL, "pay_type" varchar NOT NULL, "rate" varchar NOT NULL, "currency" varchar DEFAULT 'USD' NOT NULL, "frequency" varchar DEFAULT 'hourly' NOT NULL, "effective_from" date NOT NULL, "effective_to" date, "recorded_at" datetime(6) NOT NULL, "recorded_by" varchar);
CREATE INDEX "index_compensations_on_person_id" ON "compensations" ("person_id") /*application='Railsgerah'*/;
CREATE INDEX "index_compensations_on_tenant_id_and_person_id" ON "compensations" ("tenant_id", "person_id") /*application='Railsgerah'*/;
CREATE TABLE "work_locations_v2" ("location_id" varchar NOT NULL PRIMARY KEY, "tenant_id" varchar DEFAULT 'demo-co' NOT NULL, "employment_id" varchar NOT NULL, "person_id" varchar NOT NULL, "state" varchar NOT NULL, "country" varchar DEFAULT 'US' NOT NULL, "city" varchar, "effective_from" date NOT NULL, "effective_to" date, "recorded_at" datetime(6) NOT NULL, "recorded_by" varchar);
CREATE INDEX "index_work_locations_v2_on_person_id" ON "work_locations_v2" ("person_id") /*application='Railsgerah'*/;
CREATE INDEX "index_work_locations_v2_on_tenant_id_and_person_id" ON "work_locations_v2" ("tenant_id", "person_id") /*application='Railsgerah'*/;
CREATE TABLE "benefit_enrollments" ("enrollment_id" varchar NOT NULL PRIMARY KEY, "tenant_id" varchar DEFAULT 'demo-co' NOT NULL, "employment_id" varchar NOT NULL, "person_id" varchar NOT NULL, "plan_code" varchar NOT NULL, "coverage_level" varchar NOT NULL, "status" varchar DEFAULT 'active' NOT NULL, "effective_from" date NOT NULL, "effective_to" date, "recorded_at" datetime(6) NOT NULL, "recorded_by" varchar);
CREATE TABLE "scheduled_leaves" ("leave_id" varchar NOT NULL PRIMARY KEY, "tenant_id" varchar DEFAULT 'demo-co' NOT NULL, "person_id" varchar NOT NULL, "employment_id" varchar, "leave_type" varchar NOT NULL, "start_date" date NOT NULL, "end_date" date NOT NULL, "status" varchar DEFAULT 'scheduled' NOT NULL, "recorded_at" datetime(6) NOT NULL, "recorded_by" varchar);
CREATE INDEX "index_scheduled_leaves_on_tenant_id_and_person_id" ON "scheduled_leaves" ("tenant_id", "person_id") /*application='Railsgerah'*/;
CREATE TABLE "jd_reviews" ("review_id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "tenant_id" varchar NOT NULL, "jd_id" varchar NOT NULL, "job_id" varchar, "role" varchar, "jd_version" integer NOT NULL, "job_level" varchar, "status" varchar NOT NULL, "source_event" varchar, "last_reviewed_at" datetime(6), "reviewed_by" varchar);
CREATE INDEX "idx_jd_reviews_lookup" ON "jd_reviews" ("tenant_id", "jd_id", "jd_version", "last_reviewed_at") /*application='Railsgerah'*/;
CREATE INDEX "idx_jd_reviews_job" ON "jd_reviews" ("tenant_id", "job_id", "jd_version", "last_reviewed_at") /*application='Railsgerah'*/;
CREATE TABLE "role_evolution_versions" ("evolution_id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "tenant_id" varchar NOT NULL, "role_key" varchar NOT NULL, "role" varchar, "job_id" varchar, "version" integer NOT NULL, "jd_id" varchar NOT NULL, "jd_version" integer NOT NULL, "job_level" varchar, "status" varchar NOT NULL, "source_event" varchar, "recorded_at" datetime(6) NOT NULL, "recorded_by" varchar NOT NULL);
CREATE UNIQUE INDEX "idx_role_evolution_tenant_role_version" ON "role_evolution_versions" ("tenant_id", "role_key", "version") /*application='Railsgerah'*/;
CREATE TABLE "applied_operations" ("operation_id" varchar NOT NULL PRIMARY KEY, "tenant_id" varchar DEFAULT 'demo-co' NOT NULL, "applied_at" datetime(6) NOT NULL, "op" varchar NOT NULL, "actor_id" varchar NOT NULL);
CREATE TABLE "audit_events" ("event_id" varchar NOT NULL PRIMARY KEY, "operation_id" varchar NOT NULL, "tenant_id" varchar DEFAULT 'demo-co' NOT NULL, "op" varchar NOT NULL, "actor_id" varchar NOT NULL, "entity_type" varchar NOT NULL, "entity_id" varchar NOT NULL, "effective_date" date, "recorded_at" datetime(6) NOT NULL, "schema_version" varchar NOT NULL, "before_json" text, "after_json" text, "detail" text, CONSTRAINT "fk_rails_1fed445954"
FOREIGN KEY ("operation_id")
  REFERENCES "applied_operations" ("operation_id")
);
CREATE INDEX "idx_audit_operation_id" ON "audit_events" ("operation_id") /*application='Railsgerah'*/;
CREATE INDEX "idx_audit_entity" ON "audit_events" ("entity_type", "entity_id") /*application='Railsgerah'*/;
CREATE INDEX "idx_audit_recorded_at" ON "audit_events" ("recorded_at") /*application='Railsgerah'*/;
CREATE INDEX "idx_audit_op" ON "audit_events" ("op") /*application='Railsgerah'*/;
CREATE INDEX "idx_audit_tenant_operation" ON "audit_events" ("tenant_id", "operation_id") /*application='Railsgerah'*/;
CREATE INDEX "idx_audit_tenant_recorded" ON "audit_events" ("tenant_id", "recorded_at") /*application='Railsgerah'*/;
CREATE TABLE "pending_commands" ("operation_id" varchar NOT NULL PRIMARY KEY, "tenant_id" varchar DEFAULT 'demo-co' NOT NULL, "op" varchar NOT NULL, "actor_id" varchar NOT NULL, "actor_role" varchar DEFAULT 'hr_staff' NOT NULL, "payload_json" text NOT NULL, "effective_from" date, "created_at" datetime(6) NOT NULL, "depends_on" varchar, "reason" text);
CREATE INDEX "idx_pending_tenant_dependency" ON "pending_commands" ("tenant_id", "depends_on") /*application='Railsgerah'*/;
CREATE TRIGGER audit_events_no_update
BEFORE UPDATE ON audit_events
BEGIN
  SELECT RAISE(ABORT, 'audit_events is append-only: UPDATE forbidden');
END;
CREATE TRIGGER audit_events_no_delete
BEFORE DELETE ON audit_events
BEGIN
  SELECT RAISE(ABORT, 'audit_events is append-only: DELETE forbidden');
END;
CREATE TRIGGER applied_operations_no_update
BEFORE UPDATE ON applied_operations
BEGIN
  SELECT RAISE(ABORT, 'applied_operations is append-only: UPDATE forbidden');
END;
CREATE TRIGGER applied_operations_no_delete
BEFORE DELETE ON applied_operations
BEGIN
  SELECT RAISE(ABORT, 'applied_operations is append-only: DELETE forbidden');
END;
CREATE UNIQUE INDEX "idx_persons_tenant_person_key" ON "persons" ("tenant_id", "person_key") /*application='Railsgerah'*/;
CREATE TABLE "integrity_requests" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "operation_id" varchar NOT NULL, "tenant_id" varchar NOT NULL, "op" varchar NOT NULL, "actor_id" varchar NOT NULL, "actor_role" varchar NOT NULL, "payload_json" text NOT NULL, "effective_from" date, "status" varchar NOT NULL, "preflight_status" text, "preflight_error_json" text, "reviewer_id" varchar, "reviewer_role" varchar, "override_reason" text, "reviewed_at" datetime(6), "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL);
CREATE UNIQUE INDEX "index_integrity_requests_on_operation_id" ON "integrity_requests" ("operation_id") /*application='Railsgerah'*/;
CREATE INDEX "index_integrity_requests_on_tenant_id_and_status" ON "integrity_requests" ("tenant_id", "status") /*application='Railsgerah'*/;
CREATE TABLE "integrity_audit_events" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "event_id" varchar NOT NULL, "operation_id" varchar, "tenant_id" varchar NOT NULL, "actor_id" varchar NOT NULL, "action" varchar NOT NULL, "detail" text NOT NULL, "recorded_at" datetime(6) NOT NULL);
CREATE UNIQUE INDEX "index_integrity_audit_events_on_event_id" ON "integrity_audit_events" ("event_id") /*application='Railsgerah'*/;
CREATE INDEX "index_integrity_audit_events_on_operation_id" ON "integrity_audit_events" ("operation_id") /*application='Railsgerah'*/;
CREATE INDEX "index_integrity_audit_events_on_tenant_id_and_recorded_at" ON "integrity_audit_events" ("tenant_id", "recorded_at") /*application='Railsgerah'*/;
CREATE TRIGGER integrity_audit_events_no_update
BEFORE UPDATE ON integrity_audit_events
BEGIN
  SELECT RAISE(ABORT, 'integrity_audit_events is append-only: UPDATE forbidden');
END;
CREATE TRIGGER integrity_audit_events_no_delete
BEFORE DELETE ON integrity_audit_events
BEGIN
  SELECT RAISE(ABORT, 'integrity_audit_events is append-only: DELETE forbidden');
END;
CREATE TABLE "legacy_employees" ("id" varchar NOT NULL PRIMARY KEY, "tenant_id" varchar DEFAULT 'demo-co' NOT NULL, "name" varchar NOT NULL, "pay_type" varchar NOT NULL, "rate" varchar NOT NULL, "termination_date" varchar);
CREATE TABLE "legacy_work_locations" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "tenant_id" varchar DEFAULT 'demo-co' NOT NULL, "employee_id" varchar NOT NULL, "state" varchar NOT NULL, "effective_date" varchar NOT NULL);
CREATE TABLE "legacy_findings" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "tenant_id" varchar DEFAULT 'demo-co' NOT NULL, "severity" varchar, "check_id" varchar, "check_name" varchar, "record_type" varchar, "record_id" varchar, "employee_id" varchar, "department" varchar, "detected" varchar, "expected" varchar, "suggested" varchar, "status" varchar DEFAULT 'Open' NOT NULL, "note" text DEFAULT '' NOT NULL);
CREATE TABLE "legacy_events" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "tenant_id" varchar DEFAULT 'demo-co' NOT NULL, "at" varchar NOT NULL, "action" varchar NOT NULL, "entity" varchar NOT NULL, "detail" text NOT NULL);
CREATE TABLE "legacy_payroll_runs" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "tenant_id" varchar DEFAULT 'demo-co' NOT NULL, "employee_id" varchar NOT NULL, "period_start" varchar NOT NULL, "period_end" varchar NOT NULL, "hours" varchar NOT NULL, "gross" varchar NOT NULL, "deductions" varchar NOT NULL, "net" varchar NOT NULL, "status" varchar NOT NULL, "created_at" varchar NOT NULL);
CREATE TABLE "legacy_benefit_cases" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "tenant_id" varchar DEFAULT 'demo-co' NOT NULL, "employee_ref" varchar NOT NULL, "reason" varchar NOT NULL, "explanation" text NOT NULL, "plan_name" varchar NOT NULL, "requested_action" text NOT NULL, "status" varchar DEFAULT 'Open' NOT NULL, "created_at" varchar NOT NULL, "updated_at" varchar NOT NULL, "created_by" varchar DEFAULT 'legacy-unknown' NOT NULL);
CREATE TABLE "legacy_benefit_case_events" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "case_id" integer NOT NULL, "tenant_id" varchar DEFAULT 'demo-co' NOT NULL, "at" varchar NOT NULL, "previous_status" varchar, "status" varchar NOT NULL, "reviewer" varchar NOT NULL, "rationale" text NOT NULL, "authority" text NOT NULL, "evidence_reference" text NOT NULL);
CREATE TABLE "legacy_performance_records" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "tenant_id" varchar DEFAULT 'demo-co' NOT NULL, "employee_id" varchar NOT NULL, "kind" varchar NOT NULL, "occurred_on" varchar NOT NULL, "summary" text NOT NULL, "author" varchar NOT NULL, "created_at" varchar NOT NULL, "acknowledged_at" varchar, "acknowledgment_note" text);
CREATE TABLE "legacy_termination_reviews" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "tenant_id" varchar DEFAULT 'demo-co' NOT NULL, "employee_id" varchar NOT NULL, "proposed_date" varchar NOT NULL, "reason" varchar NOT NULL, "documentation_status" varchar NOT NULL, "reviewer" varchar NOT NULL, "note" text NOT NULL, "created_at" varchar NOT NULL);
CREATE TABLE "legacy_employee_versions" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "tenant_id" varchar DEFAULT 'demo-co' NOT NULL, "employee_id" varchar NOT NULL, "effective_date" varchar NOT NULL, "department" varchar NOT NULL, "position" varchar NOT NULL, "manager_id" varchar, "employment_status" varchar NOT NULL, "pay_rate" varchar NOT NULL, "changed_by" varchar NOT NULL, "created_at" varchar NOT NULL);
CREATE TABLE "legacy_exceptions" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "tenant_id" varchar DEFAULT 'demo-co' NOT NULL, "kind" varchar NOT NULL, "source_ref" varchar NOT NULL, "description" text NOT NULL, "status" varchar DEFAULT 'Open' NOT NULL, "created_by" varchar NOT NULL, "created_at" varchar NOT NULL, "updated_at" varchar NOT NULL);
CREATE TABLE "legacy_exception_events" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "exception_id" integer NOT NULL, "tenant_id" varchar DEFAULT 'demo-co' NOT NULL, "at" varchar NOT NULL, "actor" varchar NOT NULL, "previous_status" varchar, "status" varchar NOT NULL, "note" text NOT NULL);
CREATE TABLE "legacy_occupation_references" ("code" varchar NOT NULL PRIMARY KEY, "tenant_id" varchar DEFAULT 'demo-co' NOT NULL, "title" varchar NOT NULL, "description" text NOT NULL, "source_version" varchar NOT NULL);
CREATE TABLE "legacy_job_descriptions" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "tenant_id" varchar DEFAULT 'demo-co' NOT NULL, "occupation_code" varchar, "job_title" varchar NOT NULL, "department" varchar NOT NULL, "created_by" varchar NOT NULL, "created_at" varchar NOT NULL);
CREATE TABLE "legacy_jd_versions" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "job_id" integer NOT NULL, "tenant_id" varchar DEFAULT 'demo-co' NOT NULL, "version" integer NOT NULL, "summary" text NOT NULL, "duties" text NOT NULL, "qualifications" text NOT NULL, "status" varchar NOT NULL, "author" varchar NOT NULL, "created_at" varchar NOT NULL, "approved_by" varchar, "approved_at" varchar);
CREATE TABLE "legacy_wage_references" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "tenant_id" varchar DEFAULT 'demo-co' NOT NULL, "source" varchar NOT NULL, "source_year" varchar NOT NULL, "occupation_code" varchar NOT NULL, "occupation_title" varchar NOT NULL, "area" varchar NOT NULL, "wage_type" varchar NOT NULL, "p10" varchar, "p25" varchar, "median" varchar, "p75" varchar, "p90" varchar, "mean" varchar, "imported_at" varchar NOT NULL);
CREATE TABLE "legacy_users" ("username" varchar NOT NULL PRIMARY KEY, "tenant_id" varchar DEFAULT 'demo-co' NOT NULL, "display" varchar NOT NULL, "role" varchar NOT NULL, "pw" varchar NOT NULL);
CREATE TABLE "legacy_sessions" ("token_hash" varchar NOT NULL PRIMARY KEY, "tenant_id" varchar DEFAULT 'demo-co' NOT NULL, "username" varchar NOT NULL, "expires" float NOT NULL);
CREATE TABLE "legacy_requests" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "tenant_id" varchar DEFAULT 'demo-co' NOT NULL, "text" varchar NOT NULL, "requester" varchar NOT NULL, "kind" varchar, "employee_id" varchar, "params" text NOT NULL, "problems" text NOT NULL, "status" varchar NOT NULL, "created_at" varchar NOT NULL, "decided_by" varchar, "decided_at" varchar);
CREATE TABLE "legacy_request_tasks" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "request_id" integer NOT NULL, "tenant_id" varchar DEFAULT 'demo-co' NOT NULL, "title" varchar NOT NULL, "status" varchar DEFAULT 'Pending' NOT NULL);
CREATE TABLE "legacy_pay_jd_checks" ("request_id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "job_id" integer, "version" integer, "reviewed_by" varchar, "reviewed_at" varchar, "tenant_id" varchar DEFAULT 'demo-co' NOT NULL);
CREATE TABLE "occupation_references" ("code" varchar NOT NULL PRIMARY KEY, "title" varchar NOT NULL, "description" text NOT NULL, "source_version" varchar NOT NULL, "imported_at" datetime(6) NOT NULL);
CREATE TABLE "job_descriptions" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "occupation_code" varchar, "job_title" varchar NOT NULL, "department" varchar NOT NULL, "created_by" varchar NOT NULL, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL, "tenant_id" varchar DEFAULT 'demo-co' NOT NULL /*application='Railsgerah'*/, CONSTRAINT "fk_rails_0d467142f9"
FOREIGN KEY ("occupation_code")
  REFERENCES "occupation_references" ("code")
);
CREATE TABLE "jd_versions" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "job_description_id" integer NOT NULL, "version" integer NOT NULL, "summary" text NOT NULL, "duties" text NOT NULL, "qualifications" text NOT NULL, "status" varchar NOT NULL, "author" varchar NOT NULL, "approved_at" datetime(6), "approved_by" varchar, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL, "job_level" varchar /*application='Railsgerah'*/, CONSTRAINT "fk_rails_8b2a51a716"
FOREIGN KEY ("job_description_id")
  REFERENCES "job_descriptions" ("id")
);
CREATE INDEX "index_jd_versions_on_job_description_id" ON "jd_versions" ("job_description_id") /*application='Railsgerah'*/;
CREATE UNIQUE INDEX "index_jd_versions_on_job_description_id_and_version" ON "jd_versions" ("job_description_id", "version") /*application='Railsgerah'*/;
CREATE INDEX "index_job_descriptions_on_tenant_id_and_id" ON "job_descriptions" ("tenant_id", "id") /*application='Railsgerah'*/;
INSERT INTO "schema_migrations" (version) VALUES
('20261228080000'),
('20261228070000'),
('20261228060000'),
('20261228050000'),
('20261228042000'),
('20261228040000');
