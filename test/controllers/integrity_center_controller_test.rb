require "test_helper"
require "tempfile"

class IntegrityCenterControllerTest < ActionDispatch::IntegrationTest
  test "blocked termination can be approved with a reasoned exception" do
    person = Person.create!(
      person_id: "person_integrity",
      tenant_id: "demo-co",
      legal_name: "Integrity Employee",
      created_at: Time.current
    )
    employment = Employment.create!(
      employment_id: "employment_integrity",
      tenant_id: "demo-co",
      person_id: person.person_id,
      status: "active",
      effective_from: Date.new(2026, 1, 1),
      recorded_at: Time.current
    )
    ScheduledLeave.create!(
      leave_id: "leave_integrity",
      tenant_id: "demo-co",
      person_id: person.person_id,
      employment_id: employment.employment_id,
      leave_type: "medical",
      start_date: Date.new(2026, 3, 10),
      end_date: Date.new(2026, 3, 20),
      status: "scheduled",
      recorded_at: Time.current
    )

    post integrity_preflight_path, params: {
      tenant_id: "demo-co",
      actor_id: "hr_staff_1",
      actor_role: "hr_staff",
      op: "terminate_employee",
      operation_id: "integrity_term_1",
      effective_from: "2026-03-14",
      payload: {
        person_id: person.person_id,
        reason_code: "resignation"
      }.to_json
    }

    request = IntegrityRequest.find_by!(operation_id: "integrity_term_1")
    assert_equal "Blocked", request.status
    assert_equal "scheduled_leave_conflict", JSON.parse(request.preflight_error_json)["code"]

    post approve_integrity_exception_path(request), params: {
      reviewer_id: "approver_1",
      reviewer_role: "approver",
      exception_reason: "Approved exception"
    }

    assert_equal "Approved", request.reload.status
    assert_equal "Approved exception", request.override_reason
    assert_equal Date.new(2026, 3, 14), employment.reload.effective_to
    assert_equal "exception_approved",
      IntegrityAuditEvent.where(operation_id: request.operation_id).order(:recorded_at).last.action
  end

  test "requester cannot approve their own change" do
    post integrity_preflight_path, params: {
      tenant_id: "demo-co",
      actor_id: "hr_staff_1",
      actor_role: "hr_staff",
      op: "hire_employee",
      operation_id: "integrity_hire_1",
      effective_from: "2026-01-15",
      payload: { legal_name: "Integrity Hire" }.to_json
    }

    request = IntegrityRequest.find_by!(operation_id: "integrity_hire_1")
    post approve_integrity_request_path(request), params: {
      reviewer_id: "hr_staff_1",
      reviewer_role: "approver"
    }

    assert_equal "Pending approval", request.reload.status
  end

  test "Integrity Center accepts O*NET CSV and lists the imported occupation" do
    Tempfile.create(["onet", ".csv"]) do |file|
      file.write(
        "O*NET-SOC Code,Title,Description\n" \
        "11-1011.00,Chief Executives,Direct operations of an organization.\n"
      )
      file.rewind
      post integrity_onet_import_path, params: {
        source_version: "O*NET 31.0",
        onet_file: Rack::Test::UploadedFile.new(file.path, "text/csv")
      }
    end

    assert_redirected_to integrity_center_path
    follow_redirect!
    assert_response :success
    assert_empty css_select(".alert").map(&:text)
    assert_equal "Chief Executives", OccupationReference.find("11-1011.00").title

    get integrity_center_path
    assert_response :success
    assert_select "h2", "Import O*NET Occupation Data"
    assert_select "li", /Chief Executives/
  end
end
