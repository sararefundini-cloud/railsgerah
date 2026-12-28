class IntegrityCenterController < ApplicationController
  def index
    tenant_id = params[:tenant_id].presence || "demo-co"
    @requests = IntegrityRequest.where(tenant_id: tenant_id).order(created_at: :desc).limit(100)
    @audit_events = IntegrityAuditEvent.where(tenant_id: tenant_id).order(recorded_at: :desc).limit(100)
    @occupation_references = OccupationReference.order(:title).limit(100)
    @occupation_count = OccupationReference.count
  end

  def show
    @request = find_request
  end

  def preflight
    result = IntegrityWorkflow.submit(
      raw: {
        "operation_id" => params[:operation_id].presence,
        "op" => params[:op],
        "effective_from" => params[:effective_from].presence,
        "payload" => parse_payload,
        "schema_version" => "1.0"
      }.compact,
      tenant_id: params[:tenant_id].presence || "demo-co",
      actor_id: params[:actor_id],
      role: params[:actor_role].presence || "hr_staff"
    )
    redirect_to integrity_request_path(result[:request]), notice: preflight_notice(result)
  rescue ArgumentError, ActiveRecord::RecordInvalid => error
    redirect_to integrity_center_path, alert: error.message
  end

  def approve
    request = find_request
    result = IntegrityWorkflow.approve(
      request: request,
      reviewer_id: params[:reviewer_id],
      reviewer_role: params[:reviewer_role].presence || "approver"
    )
    redirect_to integrity_request_path(request), notice: "HR change approved and applied."
  rescue ArgumentError => error
    redirect_to integrity_request_path(request), alert: error.message
  end

  def approve_exception
    request = find_request
    result = IntegrityWorkflow.approve(
      request: request,
      reviewer_id: params[:reviewer_id],
      reviewer_role: params[:reviewer_role].presence || "approver",
      exception_reason: params[:exception_reason]
    )
    redirect_to integrity_request_path(request), notice: "Authorized exception approved and applied."
  rescue ArgumentError => error
    redirect_to integrity_request_path(request), alert: error.message
  end

  def reject
    request = find_request
    IntegrityWorkflow.reject(
      request: request,
      reviewer_id: params[:reviewer_id],
      reviewer_role: params[:reviewer_role].presence || "approver"
    )
    redirect_to integrity_request_path(request), notice: "HR change rejected."
  rescue ArgumentError => error
    redirect_to integrity_request_path(request), alert: error.message
  end

  def import_onet
    upload = params[:onet_file]
    imported = OnetOccupationImporter.call(
      file: upload,
      source_version: params[:source_version]
    )
    IntegrityAuditEvent.create!(
      event_id: "int_#{SecureRandom.hex(6)}",
      tenant_id: "demo-co",
      actor_id: "local-import",
      action: "onet_occupations_imported",
      detail: "#{imported} occupation records imported from #{upload.original_filename}",
      recorded_at: Time.current
    )
    redirect_to integrity_center_path, notice: "Imported #{imported} O*NET occupation records."
  rescue ArgumentError, ActiveRecord::RecordInvalid => error
    redirect_to integrity_center_path, alert: error.message
  end

  private

  def find_request
    IntegrityRequest.find(params[:id])
  end

  def parse_payload
    raw = params[:payload].to_s
    JSON.parse(raw.presence || "{}")
  rescue JSON::ParserError
    raise ArgumentError, "Payload must be valid JSON"
  end

  def preflight_notice(result)
    return "Policy check blocked this change before it was applied." if result[:request].status == "Blocked"
    "Preflight passed. The change is awaiting approval."
  end
end
