require "test_helper"

class RecordJdReviewTest < ActiveSupport::TestCase
  test "preserves review history and versions changed role snapshots" do
    attributes = {
      jd_id: "jd_analyst",
      job_id: "job_analyst",
      role: "Analyst",
      jd_version: 1,
      job_level: "L3",
      status: "ACTIVE",
      source_event: "annual_review"
    }

    first = Mutations::RecordJdReview.call(
      attributes,
      tenant_id: "tenant_a",
      actor_id: "admin_1"
    )
    same_snapshot = Mutations::RecordJdReview.call(
      attributes.merge(last_reviewed_at: 1.day.ago.iso8601),
      tenant_id: "tenant_a",
      actor_id: "admin_1"
    )
    evolved = Mutations::RecordJdReview.call(
      attributes.merge(jd_id: "jd_analyst_v2", jd_version: 2, job_level: "L4"),
      tenant_id: "tenant_a",
      actor_id: "admin_1"
    )

    assert_equal 1, first[:role_evolution_version]
    assert_equal 1, same_snapshot[:role_evolution_version]
    assert_equal 2, evolved[:role_evolution_version]
    assert_equal 3, JdReview.where(tenant_id: "tenant_a").count
    assert_equal [1, 2], RoleEvolutionVersion.where(tenant_id: "tenant_a")
      .order(:version).pluck(:version)
    assert_equal "jd_analyst", RoleEvolutionVersion.find_by!(version: 1).jd_id
  end
end
