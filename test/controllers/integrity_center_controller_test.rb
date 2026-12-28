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

  test "job description drafts require separate approval and create JD gate reviews" do
    OccupationReference.create!(
      code: "11-1011.00",
      title: "Chief Executives",
      description: "Direct operations of an organization.",
      source_version: "O*NET 31.0",
      imported_at: Time.current
    )
    post create_job_description_path, params: {
      tenant_id: "demo-co",
      actor_id: "author_1",
      actor_role: "hr_staff",
      occupation_code: "11-1011.00",
      job_title: "Operations Director",
      department: "Operations",
      job_level: "L4",
      summary: "Lead operating teams.",
      duties: "Plan and coordinate daily operations.",
      qualifications: "Relevant management experience."
    }

    job = JobDescription.find_by!(job_title: "Operations Director")
    first_version = job.jd_versions.sole
    assert_equal "Draft", first_version.status

    post approve_job_description_path(job), params: {
      tenant_id: "demo-co",
      reviewer_id: "author_1",
      reviewer_role: "approver"
    }
    assert_equal "Draft", first_version.reload.status
    assert_empty JdReview.where(jd_id: job.id.to_s)

    post approve_job_description_path(job), params: {
      tenant_id: "demo-co",
      reviewer_id: "reviewer_1",
      reviewer_role: "approver"
    }
    assert_equal "Approved", first_version.reload.status
    review = JdReview.find_by!(tenant_id: "demo-co", jd_id: job.id.to_s)
    assert_equal 1, review.jd_version
    assert_equal "L4", review.job_level
    assert_equal "reviewer_1", review.reviewed_by
    gate_result = Mutations::Submit.call(
      {
        operation_id: "hire_from_approved_jd",
        op: "hire_employee",
        effective_from: "2026-04-01",
        payload: {
          legal_name: "JD Gate Hire",
          jd_id: job.id.to_s,
          jd_version: 1,
          job_level: "L4",
          hire_level: "L4"
        }
      },
      actor_id: "hr_staff_2",
      tenant_id: "demo-co",
      role: "hr_staff"
    )
    assert_equal "applied", gate_result[:status], gate_result.inspect

    post revise_job_description_path(job), params: {
      tenant_id: "demo-co",
      actor_id: "author_2",
      actor_role: "hr_staff",
      job_level: "L5",
      summary: "Lead expanded operating teams.",
      duties: "Set strategy and coordinate daily operations.",
      qualifications: "Relevant senior management experience."
    }
    second_version = job.jd_versions.order(:version).last
    assert_equal 2, second_version.version
    assert_equal "Draft", second_version.status

    post approve_job_description_path(job), params: {
      tenant_id: "demo-co",
      reviewer_id: "reviewer_2",
      reviewer_role: "admin"
    }
    assert_equal "Approved", second_version.reload.status
    assert_equal 2, JdReview.where(tenant_id: "demo-co", jd_id: job.id.to_s).count
    assert_equal 2, RoleEvolutionVersion.where(tenant_id: "demo-co").maximum(:version)
  end
end
