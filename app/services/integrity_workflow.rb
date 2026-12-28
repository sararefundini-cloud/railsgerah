require "json"
require "securerandom"

class IntegrityWorkflow
  PREVIEW_ROLES = %w[hr_staff admin].freeze
  APPROVER_ROLES = %w[approver admin].freeze

  def self.submit(raw:, tenant_id:, actor_id:, role:)
    new.submit(raw: raw, tenant_id: tenant_id, actor_id: actor_id, role: role)
  end

  def self.approve(request:, reviewer_id:, reviewer_role:, exception_reason: nil)
    new.approve(request: request, reviewer_id: reviewer_id, reviewer_role: reviewer_role,
      exception_reason: exception_reason)
  end

  def self.reject(request:, reviewer_id:, reviewer_role:)
    new.reject(request: request, reviewer_id: reviewer_id, reviewer_role: reviewer_role)
  end

  def submit(raw:, tenant_id:, actor_id:, role:)
    raise ArgumentError, "actor_id is required" if actor_id.blank?
    raise ArgumentError, "tenant_id is required" if tenant_id.blank?
    raise ArgumentError, "Role '#{role}' cannot submit HR changes" unless PREVIEW_ROLES.include?(role)

    data = raw.is_a?(String) ? JSON.parse(raw) : raw
    raise ArgumentError, "Change must be a JSON object" unless data.is_a?(Hash)
    data = data.deep_stringify_keys
    data["operation_id"] = data["operation_id"].presence || "op_#{SecureRandom.hex(6)}"

    response = nil
    ActiveRecord::Base.transaction(requires_new: true) do
      response = Mutations::Submit.call(
        data,
        actor_id: actor_id,
        tenant_id: tenant_id,
        role: role
      )
      raise ActiveRecord::Rollback
    end

    status = case response[:status]
    when "rejected"
      "Blocked"
    when "pending"
      "Pending approval"
    else
      "Pending approval"
    end

    request = IntegrityRequest.create!(
      operation_id: data["operation_id"],
      tenant_id: tenant_id,
      op: data["op"].to_s,
      actor_id: actor_id,
      actor_role: role,
      payload_json: JSON.generate(data["payload"] || {}),
      effective_from: data["effective_from"].presence,
      status: status,
      preflight_status: response[:status],
      preflight_error_json: response[:error].present? ? JSON.generate(response[:error]) : nil
    )
    audit(
      operation_id: request.operation_id,
      tenant_id: tenant_id,
      actor_id: actor_id,
      action: status == "Blocked" ? "preflight_blocked" : "preflight_passed",
      detail: "#{request.op} preflight: #{response[:status]}"
    )
    { request: request, preflight: response }
  rescue JSON::ParserError
    raise ArgumentError, "Payload must be valid JSON"
  end

  def approve(request:, reviewer_id:, reviewer_role:, exception_reason: nil)
    validate_reviewer!(request, reviewer_id, reviewer_role)
    raise ArgumentError, "Requester cannot approve their own HR change" if
      request.actor_id.casecmp?(reviewer_id)

    payload = request.payload
    if exception_reason.present?
      error = request.preflight_error_json.present? ? JSON.parse(request.preflight_error_json) : {}
      code = error["code"].to_s
      if code == "scheduled_leave_conflict"
        payload["leave_conflict_override"] = true
      elsif %w[JD_REVIEW_REQUIRED JD_LEVEL_MISMATCH JD_REVIEW_STALE].include?(code)
        payload["jd_gate_override"] = true
      else
        raise ArgumentError, "This blocked policy finding does not support an authorized exception"
      end
      payload["override_reason"] = exception_reason
    end

    raw = {
      "operation_id" => request.operation_id,
      "op" => request.op,
      "effective_from" => request.effective_from&.iso8601,
      "payload" => payload,
      "schema_version" => "1.0"
    }

    response = Mutations::Submit.call(
      raw,
      actor_id: request.actor_id,
      tenant_id: request.tenant_id,
      role: request.actor_role
    )

    if %w[applied duplicate].include?(response[:status])
      request.update!(
        status: "Approved",
        reviewer_id: reviewer_id,
        reviewer_role: reviewer_role,
        override_reason: exception_reason,
        reviewed_at: Time.current
      )
      audit(
        operation_id: request.operation_id,
        tenant_id: request.tenant_id,
        actor_id: reviewer_id,
        action: exception_reason.present? ? "exception_approved" : "request_approved",
        detail: "#{request.op} approved by #{reviewer_id}#{exception_reason.present? ? "; override reason: #{exception_reason}" : ""}"
      )
    elsif response[:status] == "pending"
      audit(
        operation_id: request.operation_id,
        tenant_id: request.tenant_id,
        actor_id: reviewer_id,
        action: "request_approved_pending_dependency",
        detail: "#{request.op} approved but queued for a dependency"
      )
      request.update!(
        status: "Pending approval",
        reviewer_id: reviewer_id,
        reviewer_role: reviewer_role,
        override_reason: exception_reason,
        reviewed_at: Time.current
      )
    else
      raise ArgumentError, response[:error].is_a?(Hash) ?
        (response[:error]["message"] || response[:error][:message] || response[:error].to_s) :
        response[:error].to_s
    end
    { request: request, response: response }
  end

  def reject(request:, reviewer_id:, reviewer_role:)
    validate_reviewer!(request, reviewer_id, reviewer_role)
    raise ArgumentError, "Requester cannot reject their own HR change" if
      request.actor_id.casecmp?(reviewer_id)

    request.update!(
      status: "Rejected",
      reviewer_id: reviewer_id,
      reviewer_role: reviewer_role,
      reviewed_at: Time.current
    )
    audit(
      operation_id: request.operation_id,
      tenant_id: request.tenant_id,
      actor_id: reviewer_id,
      action: "request_rejected",
      detail: "#{request.op} rejected by #{reviewer_id}"
    )
    request
  end

  private

  def validate_reviewer!(request, reviewer_id, reviewer_role)
    raise ArgumentError, "reviewer_id is required" if reviewer_id.blank?
    raise ArgumentError, "Role '#{reviewer_role}' cannot approve or reject HR changes" unless
      APPROVER_ROLES.include?(reviewer_role)
    raise ArgumentError, "This request is no longer awaiting approval" unless
      %w[Pending approval Blocked].include?(request.status)
  end

  def audit(operation_id:, tenant_id:, actor_id:, action:, detail:)
    IntegrityAuditEvent.create!(
      event_id: "int_#{SecureRandom.hex(6)}",
      operation_id: operation_id,
      tenant_id: tenant_id,
      actor_id: actor_id,
      action: action,
      detail: detail,
      recorded_at: Time.current
    )
  end
end
