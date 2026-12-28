require "json"

module Mutations
  class CommandQueue
    PERSON_DEPENDENT_OPERATIONS = Submit::PERSON_DEPENDENT_OPERATIONS

    def self.resolve_person!(command)
      return unless PERSON_DEPENDENT_OPERATIONS.include?(command.op)

      person_key = command.payload["person_key"].presence || command.payload["person_id"]
      return if person_key.blank?

      person = find_person(command.tenant_id, person_key)
      if person
        command.payload["person_id"] = person.person_id
        return
      end

      person_key.to_s
    end

    def self.enqueue(command:, depends_on:, role:)
      existing = PendingCommand.find_by(operation_id: command.operation_id)
      return duplicate(command) if existing&.tenant_id == command.tenant_id
      return rejected(command, "operation_id already belongs to another tenant") if existing

      PendingCommand.create!(
        operation_id: command.operation_id,
        tenant_id: command.tenant_id,
        op: command.op,
        actor_id: command.actor_id,
        actor_role: role,
        payload_json: JSON.generate(command.payload),
        effective_from: command.effective_from,
        created_at: command.created_at,
        depends_on: depends_on,
        reason: "Waiting for person reference=#{depends_on}"
      )
      {
        status: "pending",
        operation_id: command.operation_id,
        depends_on: depends_on,
        detail: "Buffered until person reference=#{depends_on} exists"
      }
    rescue ActiveRecord::RecordNotUnique
      existing = PendingCommand.find_by(operation_id: command.operation_id)
      return duplicate(command) if existing&.tenant_id == command.tenant_id
      return rejected(command, "operation_id already belongs to another tenant") if existing

      raise
    end

    def self.flush_for_person!(tenant_id:, person_id:, person_key: nil)
      matching_keys = [person_id, person_key].compact.uniq
      PendingCommand.where(tenant_id: tenant_id, depends_on: matching_keys)
        .order(:created_at).map do |pending|
          person = find_person(tenant_id, pending.depends_on)
          next unless person

          payload = JSON.parse(pending.payload_json)
          payload["person_id"] = person.person_id
          raw_command = {
            operation_id: pending.operation_id,
            op: pending.op,
            effective_from: pending.effective_from&.iso8601,
            payload: payload
          }
          actor_id = pending.actor_id
          actor_role = pending.actor_role
          pending_tenant_id = pending.tenant_id
          pending.destroy!

          Submit.call(
            raw_command,
            actor_id: actor_id,
            tenant_id: pending_tenant_id,
            role: actor_role
          )
        end.compact
    end

    def self.find_person(tenant_id, person_key)
      Person.find_by(tenant_id: tenant_id, person_id: person_key) ||
        Person.find_by(tenant_id: tenant_id, person_key: person_key)
    end
    private_class_method :find_person

    def self.duplicate(command)
      {
        status: "duplicate",
        operation_id: command.operation_id,
        detail: "operation_id already pending; no changes made"
      }
    end
    private_class_method :duplicate

    def self.rejected(command, error)
      {
        status: "rejected",
        operation_id: command.operation_id,
        error: error
      }
    end
    private_class_method :rejected
  end
end
