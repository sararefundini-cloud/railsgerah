require "test_helper"

class MutationSubmitTest < ActiveSupport::TestCase
  setup do
    @actor_id = "hr_staff_1"
    @tenant_id = "tenant_a"
  end

  test "hire applies effective-dated records and writes one audit event" do
    result = submit({
      operation_id: "hire_001",
      op: "hire_employee",
      effective_from: "2026-01-15",
      actor_id: "spoofed_actor",
      tenant_id: "other_tenant",
      payload: {
        legal_name: "Alex Example",
        rate: "25.00",
        position_title: "Analyst",
        state: "Indiana"
      }
    })

    assert_equal "applied", result[:status]
    assert_equal "tenant_a", Person.find(result[:result][:person_id]).tenant_id
    assert_equal @actor_id, AppliedOperation.find("hire_001").actor_id
    assert_equal "2026-01-15", Employment.find(result[:result][:employment_id]).effective_from.iso8601
    assert_equal "25.00", Compensation.find(result[:result][:compensation_id]).rate
    assert_equal 1, AuditEvent.where(operation_id: "hire_001").count
  end

  test "an applied operation id is idempotent" do
    command = {
      operation_id: "hire_once",
      op: "hire_employee",
      effective_from: "2026-01-15",
      payload: { legal_name: "Alex Example" }
    }

    first = submit(command)
    second = submit(command)

    assert_equal "applied", first[:status]
    assert_equal "duplicate", second[:status]
    assert_equal 1, Person.count
    assert_equal 1, AuditEvent.where(operation_id: "hire_once").count
  end

  test "hire level mismatch is rejected without creating data" do
    result = submit(
      operation_id: "hire_bad_level",
      op: "hire_employee",
      effective_from: "2026-01-15",
      payload: {
        legal_name: "Alex Example",
        jd_id: "jd_1",
        jd_version: 1,
        job_level: "L4",
        hire_level: "L3"
      }
    )

    assert_equal "rejected", result[:status]
    assert_equal "JD_LEVEL_MISMATCH", result[:error][:code]
    assert_empty Person.all
    assert_not AppliedOperation.exists?(operation_id: "hire_bad_level")
  end

  test "termination conflicts with leave unless a reasoned override is provided" do
    person = create_person("person_term")
    employment = create_employment(person, "employment_term")
    ScheduledLeave.create!(
      leave_id: "leave_term",
      tenant_id: @tenant_id,
      person_id: person.person_id,
      employment_id: employment.employment_id,
      leave_type: "medical",
      start_date: "2026-03-10",
      end_date: "2026-03-20",
      status: "scheduled",
      recorded_at: Time.current
    )
    command = {
      operation_id: "term_blocked",
      op: "terminate_employee",
      effective_from: "2026-03-14",
      payload: { person_id: person.person_id, reason_code: "resignation" }
    }

    blocked = submit(command)
    assert_equal "rejected", blocked[:status]
    assert_equal "scheduled_leave_conflict", blocked[:error][:code]
    assert_nil AppliedOperation.find_by(operation_id: "term_blocked")
    assert_nil employment.reload.effective_to

    applied = submit(
      command.merge(
        operation_id: "term_override",
        payload: command[:payload].merge(
          leave_conflict_override: true,
          override_reason: "Approved exception"
        )
      )
    )

    assert_equal "applied", applied[:status]
    assert_equal "Approved exception", applied[:result][:leave_conflict_override][:reason]
    assert_equal Date.new(2026, 3, 14), employment.reload.effective_to
  end

  test "buffers a command for a missing person and flushes it after hire" do
    pending = submit(
      operation_id: "leave_pending",
      op: "schedule_leave",
      payload: {
        person_id: "person_pending",
        leave_type: "vacation",
        start_date: "2026-02-01",
        end_date: "2026-02-05"
      }
    )
    assert_equal "pending", pending[:status]

    hired = submit(
      operation_id: "hire_pending",
      op: "hire_employee",
      effective_from: "2026-01-15",
      payload: { person_id: "person_pending", legal_name: "Pending Person" }
    )

    assert_equal "applied", hired[:status]
    assert_equal ["applied"], hired[:flushed].map { |result| result[:status] }
    assert_equal 1, ScheduledLeave.where(person_id: "person_pending").count
    assert_empty PendingCommand.all
  end

  test "flushes an early termination when a hire supplies the matching person key" do
    temp_key = "person_future_1"
    pending = submit(
      operation_id: "term_early",
      op: "terminate_employee",
      effective_from: "2026-06-01",
      payload: { person_key: temp_key, reason_code: "voluntary_resignation" }
    )
    assert_equal "pending", pending[:status]

    hired = submit(
      operation_id: "hire_then_flush",
      op: "hire_employee",
      effective_from: "2026-01-01",
      payload: { legal_name: "Future Person", person_key: temp_key }
    )

    assert_equal "applied", hired[:status]
    assert_equal ["applied"], hired[:flushed].map { |result| result[:status] }
    person = Person.find_by!(tenant_id: @tenant_id, person_key: temp_key)
    assert_equal "terminated", Employment.where(person_id: person.person_id, effective_to: nil).sole.status
    assert_empty PendingCommand.all
  end

  test "stale job description blocks compensation changes unless overridden" do
    person = create_person("person_comp")
    employment = create_employment(person, "employment_comp")
    Compensation.create!(
      compensation_id: "comp_current",
      tenant_id: @tenant_id,
      employment_id: employment.employment_id,
      person_id: person.person_id,
      pay_type: "hourly",
      rate: "25.00",
      effective_from: "2020-01-01",
      recorded_at: Time.current,
      recorded_by: @actor_id
    )
    JdReview.create!(
      tenant_id: @tenant_id,
      jd_id: "jd_comp",
      jd_version: 1,
      status: "ACTIVE",
      last_reviewed_at: 400.days.ago,
      reviewed_by: @actor_id
    )
    command = {
      operation_id: "comp_stale",
      op: "update_compensation",
      effective_from: "2026-04-01",
      payload: {
        person_id: person.person_id,
        jd_id: "jd_comp",
        jd_version: 1,
        old_rate: "25.00",
        rate: "28.50",
        reason_code: "merit_increase"
      }
    }

    blocked = submit(command)
    assert_equal "rejected", blocked[:status]
    assert_equal "JD_REVIEW_REQUIRED", blocked[:error][:code]
    assert_equal 1, Compensation.where(person_id: person.person_id).count

    applied = submit(
      command.merge(
        operation_id: "comp_override",
        payload: command[:payload].merge(
          jd_gate_override: true,
          override_reason: "Documented review exception"
        )
      )
    )

    assert_equal "applied", applied[:status]
    assert_equal "Documented review exception",
      applied[:result][:jd_gate][:jd_gate_override][:reason]
    assert_equal 2, Compensation.where(person_id: person.person_id).count
  end

  test "rejects a reporting-line cycle" do
    person = create_person("person_cycle_a")
    manager = create_person("person_cycle_b")
    create_employment(person, "employment_cycle_a")
    create_employment(manager, "employment_cycle_b")
    Position.create!(
      position_id: "position_cycle",
      tenant_id: @tenant_id,
      title: "Analyst",
      created_at: Time.current
    )
    Placement.create!(
      placement_id: "placement_cycle_a",
      tenant_id: @tenant_id,
      employment_id: "employment_cycle_a",
      person_id: person.person_id,
      position_id: "position_cycle",
      reports_to_person_id: manager.person_id,
      effective_from: "2020-01-01",
      recorded_at: Time.current
    )
    Placement.create!(
      placement_id: "placement_cycle_b",
      tenant_id: @tenant_id,
      employment_id: "employment_cycle_b",
      person_id: manager.person_id,
      position_id: "position_cycle",
      effective_from: "2020-01-01",
      recorded_at: Time.current
    )

    result = submit(
      operation_id: "cycle_rejected",
      op: "set_reports_to",
      effective_from: "2026-02-01",
      payload: {
        person_id: manager.person_id,
        reports_to_person_id: person.person_id
      }
    )

    assert_equal "rejected", result[:status]
    assert_includes result[:error], "reporting cycle"
    assert_nil Placement.find("placement_cycle_b").effective_to
  end

  test "scopes person lookups to the authenticated tenant" do
    person = Person.create!(
      person_id: "person_other_tenant",
      tenant_id: "tenant_b",
      legal_name: "Other Tenant Person",
      created_at: Time.current
    )

    result = submit(
      operation_id: "term_other_tenant",
      op: "terminate_employee",
      effective_from: "2026-03-14",
      payload: { person_id: person.person_id, reason_code: "resignation" }
    )

    assert_equal "pending", result[:status]
    assert_equal "tenant_a", PendingCommand.find("term_other_tenant").tenant_id
    assert_nil person.reload.employments.first
  end

  private

  def submit(command)
    Mutations::Submit.call(
      command,
      actor_id: @actor_id,
      tenant_id: @tenant_id,
      role: "hr_staff"
    )
  end

  def create_person(person_id)
    Person.create!(
      person_id: person_id,
      tenant_id: @tenant_id,
      legal_name: "Example Person",
      created_at: Time.current
    )
  end

  def create_employment(person, employment_id)
    Employment.create!(
      employment_id: employment_id,
      tenant_id: @tenant_id,
      person_id: person.person_id,
      status: "active",
      employment_type: "full_time",
      hire_date: "2020-01-01",
      effective_from: "2020-01-01",
      recorded_at: Time.current,
      recorded_by: @actor_id
    )
  end
end
