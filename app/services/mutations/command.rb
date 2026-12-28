module Mutations
  class Command
    OPERATIONS = %w[
      hire_employee
      schedule_leave
      terminate_employee
      rehire_employee
      transfer_position
      update_compensation
      update_work_location
      enroll_benefit
      change_benefit
      record_time
      set_reports_to
      create_position
      create_org_unit
    ].freeze

    attr_reader :operation_id, :op, :actor_id, :tenant_id, :payload,
      :effective_from, :created_at, :schema_version

    def initialize(raw, actor_id:, tenant_id:)
      raise ArgumentError, "Command must be a JSON object" unless raw.is_a?(Hash)

      data = raw.deep_stringify_keys
      @op = data["op"].to_s
      raise ArgumentError, "op is required" if @op.empty?
      raise ArgumentError, "Unknown operation: #{@op}" unless OPERATIONS.include?(@op)

      @operation_id = data["operation_id"].presence || "op_#{SecureRandom.hex(6)}"
      @actor_id = required_identity(actor_id, "actor_id")
      @tenant_id = required_identity(tenant_id, "tenant_id")
      @payload = data["payload"]
      raise ArgumentError, "payload must be an object" unless @payload.is_a?(Hash)

      @effective_from = parse_date(data["effective_from"], "effective_from")
      @created_at = Time.current
      @schema_version = data["schema_version"].presence || "1.0"
    end

    private

    def required_identity(value, name)
      unless value.is_a?(String) && value.present?
        raise ArgumentError, "#{name} is required"
      end

      value.strip
    end

    def parse_date(value, field_name)
      return if value.nil?

      raise ArgumentError, "#{field_name} must be YYYY-MM-DD" unless value.is_a?(String)

      Date.iso8601(value).iso8601
    rescue Date::Error
      raise ArgumentError, "#{field_name} must be YYYY-MM-DD"
    end
  end
end
