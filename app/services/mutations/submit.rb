require "json"

module Mutations
  class Submit
    ALLOWED_ROLES = {
      "hire_employee" => %w[hr_staff admin],
      "schedule_leave" => %w[hr_staff admin],
      "terminate_employee" => %w[hr_staff admin],
      "rehire_employee" => %w[hr_staff admin],
      "transfer_position" => %w[hr_staff admin],
      "update_compensation" => %w[hr_staff admin],
      "update_work_location" => %w[hr_staff admin],
      "enroll_benefit" => %w[hr_staff admin],
      "change_benefit" => %w[hr_staff admin],
      "record_time" => %w[hr_staff admin],
      "set_reports_to" => %w[hr_staff admin],
      "create_position" => %w[admin],
      "create_org_unit" => %w[admin]
    }.freeze

    PERSON_DEPENDENT_OPERATIONS = %w[
      terminate_employee
      schedule_leave
      update_compensation
      update_work_location
      transfer_position
      enroll_benefit
      set_reports_to
    ].freeze

    def self.call(raw, actor_id:, tenant_id:, role:)
      new.call(raw, actor_id: actor_id, tenant_id: tenant_id, role: role)
    end

    def call(raw, actor_id:, tenant_id:, role:)
      command = Command.new(raw, actor_id: actor_id, tenant_id: tenant_id)
      execute(command, role: role)
    rescue ArgumentError => error
      rejected(raw, error.message)
    end

    private

    def execute(command, role:)
      existing = AppliedOperation.find_by(operation_id: command.operation_id)
      return duplicate_response(command) if existing&.tenant_id == command.tenant_id
      return rejected(command, "operation_id already belongs to another tenant") if existing

      allowed_roles = ALLOWED_ROLES.fetch(command.op, [])
      unless role == "admin" || allowed_roles.include?(role)
        return rejected(command, "Role '#{role}' is not allowed to perform '#{command.op}'")
      end

      dependency = CommandQueue.resolve_person!(command)
      if dependency
        return CommandQueue.enqueue(command: command, depends_on: dependency, role: role)
      end

      response = nil
      ActiveRecord::Base.transaction(requires_new: true) do
        existing = AppliedOperation.find_by(operation_id: command.operation_id)
        if existing
          response = existing.tenant_id == command.tenant_id ?
            duplicate_response(command) :
            rejected(command, "operation_id already belongs to another tenant")
          next
        end

        AppliedOperation.create!(
          operation_id: command.operation_id,
          tenant_id: command.tenant_id,
          applied_at: command.created_at,
          op: command.op,
          actor_id: command.actor_id
        )

        result = Apply.call(command)
        event = AuditEvent.create!(
          event_id: new_id("evt_"),
          operation_id: command.operation_id,
          tenant_id: command.tenant_id,
          op: command.op,
          actor_id: command.actor_id,
          entity_type: "person",
          entity_id: result[:person_id] || result[:employment_id] || "unknown",
          effective_date: command.effective_from,
          recorded_at: command.created_at,
          schema_version: command.schema_version,
          after_json: JSON.generate(result),
          detail: audit_detail(command, result)
        )
        flushed = command.op == "hire_employee" && result[:person_id] ?
          CommandQueue.flush_for_person!(
            tenant_id: command.tenant_id,
            person_id: result[:person_id],
            person_key: result[:person_key]
          ) : []

        response = {
          status: "applied",
          operation_id: command.operation_id,
          result: result,
          events: [serialize_event(event)],
          flushed: flushed
        }
      end
      response
    rescue MutationError => error
      rejected(command, error.as_json)
    rescue ArgumentError, ActiveRecord::RecordInvalid => error
      rejected(command, error.message)
    rescue ActiveRecord::RecordNotUnique
      duplicate_or_collision(command)
    end

    def duplicate_response(command)
      events = AuditEvent.where(
        tenant_id: command.tenant_id,
        operation_id: command.operation_id
      ).order(:recorded_at).map { |event| serialize_event(event) }
      {
        status: "duplicate",
        operation_id: command.operation_id,
        events: events,
        detail: "operation_id already applied; no changes made"
      }
    end

    def duplicate_or_collision(command)
      existing = AppliedOperation.find_by(operation_id: command.operation_id)
      return duplicate_response(command) if existing&.tenant_id == command.tenant_id
      return rejected(command, "operation_id already belongs to another tenant") if existing

      raise
    end

    def serialize_event(event)
      event.attributes.except("before_json", "after_json").merge(
        "before" => event.before_json && JSON.parse(event.before_json),
        "after" => event.after_json && JSON.parse(event.after_json)
      )
    end

    def audit_detail(command, result)
      override = result[:leave_conflict_override]
      return "#{command.op} applied" unless override

      "#{command.op} applied; leave conflict overridden: #{override[:reason]}"
    end

    def rejected(command_or_raw, error)
      operation_id =
        if command_or_raw.respond_to?(:operation_id)
          command_or_raw.operation_id
        elsif command_or_raw.is_a?(Hash)
          command_or_raw["operation_id"] || command_or_raw[:operation_id]
        end
      { status: "rejected", operation_id: operation_id, error: error }
    end

    def new_id(prefix)
      "#{prefix}#{SecureRandom.hex(6)}"
    end
  end
end
