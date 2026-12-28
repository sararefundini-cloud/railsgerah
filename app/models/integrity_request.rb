class IntegrityRequest < ApplicationRecord
  STATUSES = [
    "Needs clarification",
    "Pending approval",
    "Blocked",
    "Approved",
    "Rejected"
  ].freeze

  validates :operation_id, :tenant_id, :op, :actor_id, :actor_role, :status,
    presence: true
  validates :status, inclusion: { in: STATUSES }

  def payload
    JSON.parse(payload_json)
  end
end
