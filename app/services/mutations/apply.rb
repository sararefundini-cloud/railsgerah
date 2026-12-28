require "bigdecimal"

module Mutations
  class Apply
    HANDLERS = {
      "hire_employee" => :hire_employee,
      "schedule_leave" => :schedule_leave,
      "terminate_employee" => :terminate_employee,
      "update_compensation" => :update_compensation,
      "update_work_location" => :update_work_location,
      "set_reports_to" => :set_reports_to
    }.freeze

    def self.call(command)
      new(command).call
    end

    def initialize(command)
      @command = command
      @payload = command.payload
    end

    def call
      handler = HANDLERS[@command.op]
      raise ArgumentError, "Operation not yet implemented: #{@command.op}" unless handler

      send(handler)
    end

    private

    def hire_employee
      require_fields!("legal_name")
      jd_gate = jd_gate(for_hire: true)
      validate_reason_code!(@payload["reason_code"]) if @payload.key?("reason_code")

      effective = parse_date(@command.effective_from || @payload["hire_date"], "effective_from")
      raise ArgumentError, "hire_employee requires effective_from or payload.hire_date" unless effective

      person_id = @payload["person_id"].presence || new_id("person_")
      raise ArgumentError, "Person already exists" if Person.exists?(person_id: person_id)
      person_key = @payload["person_key"].presence
      if person_key && Person.exists?(tenant_id: @command.tenant_id, person_key: person_key)
        raise ArgumentError, "Person key already exists for this tenant"
      end

      manager_id = @payload["reports_to_person_id"]
      if @payload["position_title"].present? && manager_id
        OrgGraph.validate_reports_to!(
          tenant_id: @command.tenant_id,
          person_id: person_id,
          manager_id: manager_id,
          as_of: effective
        )
      end

      org_unit_id = @payload["org_unit_id"]
      if org_unit_id.present? && !OrgUnit.exists?(tenant_id: @command.tenant_id, org_unit_id: org_unit_id)
        raise ArgumentError, "Org unit org_unit_id=#{org_unit_id} does not exist"
      end

      employment_type = @payload.fetch("employment_type", "full_time")
      unless %w[full_time part_time contract temporary].include?(employment_type)
        raise ArgumentError, "Invalid employment_type: #{employment_type}"
      end

      person = Person.create!(
        person_id: person_id,
        person_key: person_key,
        tenant_id: @command.tenant_id,
        legal_name: @payload["legal_name"].strip,
        preferred_name: @payload["preferred_name"],
        created_at: @command.created_at
      )
      employment_id = new_id("emp_")
      Employment.create!(
        employment_id: employment_id,
        tenant_id: @command.tenant_id,
        person_id: person.person_id,
        status: "active",
        employment_type: employment_type,
        hire_date: effective,
        notes: @payload["notes"],
        effective_from: effective,
        recorded_at: @command.created_at,
        recorded_by: @command.actor_id
      )

      result = {
        person_id: person.person_id,
        employment_id: employment_id,
        created: %w[person employment],
        jd_gate: jd_gate
      }
      result[:person_key] = person_key if person_key
      result[:reason_code] = @payload["reason_code"] if @payload.key?("reason_code")

      if @payload["rate"].present?
        pay_type = @payload.fetch("pay_type", "hourly")
        raise ArgumentError, "Invalid pay_type: #{pay_type}" unless %w[hourly salary].include?(pay_type)

        compensation = Compensation.create!(
          compensation_id: new_id("comp_"),
          tenant_id: @command.tenant_id,
          employment_id: employment_id,
          person_id: person.person_id,
          pay_type: pay_type,
          rate: parse_amount(@payload["rate"], "rate"),
          currency: @payload.fetch("currency", "USD"),
          frequency: @payload.fetch("frequency", pay_type),
          effective_from: effective,
          recorded_at: @command.created_at,
          recorded_by: @command.actor_id
        )
        result[:compensation_id] = compensation.compensation_id
        result[:created] << "compensation"
      end

      if @payload["state"].present?
        location = WorkLocation.create!(
          location_id: new_id("loc_"),
          tenant_id: @command.tenant_id,
          employment_id: employment_id,
          person_id: person.person_id,
          state: @payload["state"],
          country: @payload.fetch("country", "US"),
          city: @payload["city"],
          effective_from: effective,
          recorded_at: @command.created_at,
          recorded_by: @command.actor_id
        )
        result[:location_id] = location.location_id
        result[:created] << "work_location"
      end

      if @payload["position_title"].present?
        position = Position.create!(
          position_id: new_id("pos_"),
          tenant_id: @command.tenant_id,
          title: @payload["position_title"],
          job_code: @payload["job_code"],
          description: @payload["description"],
          created_at: @command.created_at
        )
        placement = Placement.create!(
          placement_id: new_id("place_"),
          tenant_id: @command.tenant_id,
          employment_id: employment_id,
          person_id: person.person_id,
          position_id: position.position_id,
          org_unit_id: org_unit_id,
          reports_to_person_id: manager_id,
          effective_from: effective,
          recorded_at: @command.created_at,
          recorded_by: @command.actor_id
        )
        result[:position_id] = position.position_id
        result[:placement_id] = placement.placement_id
        result[:created].concat(%w[position placement])
      end

      result
    end

    def schedule_leave
      require_fields!("person_id", "leave_type", "start_date", "end_date")
      leave_type = @payload["leave_type"].to_s.strip
      raise ArgumentError, "leave_type must be 1-100 characters" unless leave_type.length.between?(1, 100)

      start_date = parse_date(@payload["start_date"], "start_date")
      end_date = parse_date(@payload["end_date"], "end_date")
      raise ArgumentError, "end_date must be on or after start_date" if end_date < start_date

      status = @payload.fetch("status", "scheduled")
      unless %w[scheduled active upcoming].include?(status)
        raise ArgumentError, "leave status must be scheduled, active, or upcoming"
      end

      employment = open_employment(@payload["person_id"])
      raise ArgumentError, "No open employment found for person_id=#{@payload['person_id']}" unless employment

      leave = ScheduledLeave.create!(
        leave_id: @payload["leave_id"].presence || new_id("leave_"),
        tenant_id: @command.tenant_id,
        person_id: @payload["person_id"],
        employment_id: employment.employment_id,
        leave_type: leave_type,
        start_date: start_date,
        end_date: end_date,
        status: status,
        recorded_at: @command.created_at,
        recorded_by: @command.actor_id
      )
      {
        person_id: leave.person_id,
        leave_id: leave.leave_id,
        leave_type: leave.leave_type,
        start_date: leave.start_date.iso8601,
        end_date: leave.end_date.iso8601,
        status: leave.status
      }
    end

    def terminate_employee
      require_fields!("person_id", "reason_code")
      validate_reason_code!(@payload["reason_code"])
      effective = parse_date(@command.effective_from || @payload["termination_date"], "effective_from")
      raise ArgumentError, "terminate_employee requires effective_from or payload.termination_date" unless effective

      override = @payload["leave_conflict_override"] == true
      override_reason = @payload["override_reason"]
      if override && (!override_reason.is_a?(String) || override_reason.strip.empty?)
        raise ArgumentError, "leave_conflict_override requires a non-empty override_reason"
      end
      override_reason = override_reason.strip if override

      conflicts = ScheduledLeave.where(
        tenant_id: @command.tenant_id,
        person_id: @payload["person_id"],
        status: %w[scheduled upcoming active]
      ).where("end_date >= ?", effective)
        .order(:start_date, :leave_id)
        .map do |leave|
          {
            leave_id: leave.leave_id,
            leave_type: leave.leave_type,
            start_date: leave.start_date.iso8601,
            end_date: leave.end_date.iso8601,
            status: leave.status
          }
        end
      if conflicts.any? && !override
        raise MutationError.new(
          "Termination conflicts with scheduled or active employee leave",
          code: "scheduled_leave_conflict",
          details: {
            code: "scheduled_leave_conflict",
            person_id: @payload["person_id"],
            effective_date: effective,
            conflicts: conflicts
          }
        )
      end

      employment = open_employment(@payload["person_id"])
      raise ArgumentError, "No open employment found for person_id=#{@payload['person_id']}" unless employment
      raise ArgumentError, "Employment is already terminated" if employment.status == "terminated"

      close_versions!(Employment.where(employment_id: employment.employment_id, tenant_id: @command.tenant_id), effective)
      new_employment_id = new_id("emp_")
      Employment.create!(
        employment_id: new_employment_id,
        tenant_id: @command.tenant_id,
        person_id: employment.person_id,
        status: "terminated",
        employment_type: employment.employment_type,
        hire_date: employment.hire_date,
        termination_date: effective,
        termination_reason_code: @payload["reason_code"],
        notes: @payload["notes"],
        effective_from: effective,
        recorded_at: @command.created_at,
        recorded_by: @command.actor_id
      )

      [Compensation, Placement, WorkLocation].each do |model|
        close_versions!(
          model.where(tenant_id: @command.tenant_id, person_id: employment.person_id),
          effective
        )
      end

      result = {
        person_id: employment.person_id,
        employment_id: new_employment_id,
        previous_employment_id: employment.employment_id,
        termination_date: effective,
        reason_code: @payload["reason_code"],
        status: "terminated"
      }
      result[:leave_conflict_override] = { reason: override_reason, conflicts: conflicts } if override
      result
    end

    def update_compensation
      require_fields!("person_id", "rate", "reason_code")
      gate = jd_gate
      new_rate = parse_amount(@payload["rate"], "rate")
      validate_reason_code!(@payload["reason_code"])
      submitted_old_rate = @payload["old_rate"].nil? ? nil : parse_amount(@payload["old_rate"], "old_rate")
      effective = parse_date(@command.effective_from, "effective_from")
      raise ArgumentError, "update_compensation requires effective_from" unless effective

      pay_type = @payload.fetch("pay_type", "hourly")
      raise ArgumentError, "Invalid pay_type: #{pay_type}" unless %w[hourly salary].include?(pay_type)

      employment = Employment.where(
        tenant_id: @command.tenant_id,
        person_id: @payload["person_id"],
        effective_to: nil,
        status: "active"
      ).order(effective_from: :desc).first
      raise ArgumentError, "No active employment for person_id=#{@payload['person_id']}" unless employment

      current = Compensation.where(
        tenant_id: @command.tenant_id,
        person_id: @payload["person_id"],
        effective_to: nil
      ).order(effective_from: :desc).first
      previous_rate = current && parse_amount(current.rate, "current rate")
      if submitted_old_rate
        if previous_rate && submitted_old_rate != previous_rate
          raise ArgumentError, "old_rate does not match the current compensation"
        end
        previous_rate ||= submitted_old_rate
      end
      raise ArgumentError, "old_rate is required when no current compensation exists" unless previous_rate

      close_versions!(
        Compensation.where(tenant_id: @command.tenant_id, person_id: @payload["person_id"]),
        effective
      )
      compensation = Compensation.create!(
        compensation_id: new_id("comp_"),
        tenant_id: @command.tenant_id,
        employment_id: employment.employment_id,
        person_id: employment.person_id,
        pay_type: pay_type,
        rate: new_rate,
        currency: @payload.fetch("currency", current&.currency || "USD"),
        frequency: @payload.fetch("frequency", current&.frequency || pay_type),
        effective_from: effective,
        recorded_at: @command.created_at,
        recorded_by: @command.actor_id
      )

      {
        person_id: employment.person_id,
        employment_id: employment.employment_id,
        compensation_id: compensation.compensation_id,
        rate: new_rate,
        old_rate: previous_rate,
        new_rate: new_rate,
        pay_type: pay_type,
        reason_code: @payload["reason_code"],
        effective_from: effective,
        jd_gate: gate
      }
    end

    def update_work_location
      require_fields!("person_id", "state")
      effective = parse_date(@command.effective_from, "effective_from")
      raise ArgumentError, "update_work_location requires effective_from" unless effective

      employment = open_employment(@payload["person_id"])
      raise ArgumentError, "No open employment for person_id=#{@payload['person_id']}" unless employment

      close_versions!(
        WorkLocation.where(tenant_id: @command.tenant_id, person_id: @payload["person_id"]),
        effective
      )
      location = WorkLocation.create!(
        location_id: new_id("loc_"),
        tenant_id: @command.tenant_id,
        employment_id: employment.employment_id,
        person_id: employment.person_id,
        state: @payload["state"],
        country: @payload.fetch("country", "US"),
        city: @payload["city"],
        effective_from: effective,
        recorded_at: @command.created_at,
        recorded_by: @command.actor_id
      )
      {
        person_id: employment.person_id,
        location_id: location.location_id,
        state: location.state,
        effective_from: effective
      }
    end

    def set_reports_to
      require_fields!("person_id")
      effective = parse_date(@command.effective_from, "effective_from")
      raise ArgumentError, "set_reports_to requires effective_from" unless effective

      placement = Placement.where(
        tenant_id: @command.tenant_id,
        person_id: @payload["person_id"],
        effective_to: nil
      ).order(effective_from: :desc).first
      raise ArgumentError, "No open placement found for person_id=#{@payload['person_id']}" unless placement

      manager_id = @payload["reports_to_person_id"]
      OrgGraph.validate_reports_to!(
        tenant_id: @command.tenant_id,
        person_id: @payload["person_id"],
        manager_id: manager_id,
        as_of: effective
      )
      close_versions!(Placement.where(tenant_id: @command.tenant_id, placement_id: placement.placement_id), effective)

      new_placement = Placement.create!(
        placement_id: new_id("place_"),
        tenant_id: @command.tenant_id,
        employment_id: placement.employment_id,
        person_id: placement.person_id,
        position_id: placement.position_id,
        org_unit_id: placement.org_unit_id,
        reports_to_person_id: manager_id,
        effective_from: effective,
        recorded_at: @command.created_at,
        recorded_by: @command.actor_id
      )
      {
        person_id: placement.person_id,
        placement_id: new_placement.placement_id,
        reports_to_person_id: manager_id,
        effective_from: effective
      }
    end

    def jd_gate(for_hire: false)
      promotion_backfill =
        @payload["promotion_backfill"] == true ||
        @payload["reason_code"].to_s.downcase == "promotion_backfill" ||
        @payload["source_event"].to_s.downcase == "promotion_backfill"
      jd_fields = %w[jd_id job_id role jd_version job_level hire_level source_event]
      return {} unless promotion_backfill || jd_fields.any? { |field| @payload[field].present? }

      issues = []
      if for_hire && @payload["hire_level"] && @payload["job_level"] &&
          @payload["hire_level"].to_s.strip != @payload["job_level"].to_s.strip
        issues << ["JD_LEVEL_MISMATCH", "job_level does not match hire_level"]
      end

      review = find_jd_review
      if review.nil?
        issues << ["JD_REVIEW_REQUIRED", "No matching JD review exists"]
      else
        issues << ["JD_REVIEW_REQUIRED", "The JD review is not ACTIVE"] unless review.status == "ACTIVE"
        reviewed_date = review.last_reviewed_at&.to_date
        if review.reviewed_by.blank? || reviewed_date.nil?
          issues << ["JD_REVIEW_REQUIRED", "The JD review is incomplete"]
        end
        if !for_hire && reviewed_date && (Date.current - reviewed_date).to_i > 365
          issues << ["JD_REVIEW_REQUIRED", "The JD review is older than 365 days"]
        end
        if promotion_backfill && review.source_event.blank?
          issues << ["JD_REVIEW_REQUIRED", "promotion_backfill requires a reviewed source_event"]
        end
        if promotion_backfill && @payload["source_event"].present? &&
            review.source_event != @payload["source_event"]
          issues << ["JD_REVIEW_REQUIRED", "The JD review does not cover this promotion_backfill source_event"]
        end
      end

      override = @payload["jd_gate_override"] == true || @payload["jd_review_override"] == true
      override_reason = @payload["override_reason"]
      if override && (!override_reason.is_a?(String) || override_reason.strip.empty?)
        raise ArgumentError, "JD gate override requires a non-empty override_reason"
      end
      if issues.any? && !override
        code, detail = issues.first
        raise MutationError.new("#{code}: #{detail}", code: code, details: { code: code, message: detail })
      end

      result = {
        jd_id: review&.jd_id || @payload["jd_id"] || @payload["job_id"],
        jd_version: review&.jd_version || @payload["jd_version"],
        job_level: review&.job_level || @payload["job_level"],
        status: review&.status
      }
      if override && issues.any?
        result[:jd_gate_override] = {
          reason: override_reason.strip,
          overridden_checks: issues.map { |code, detail| { code: code, detail: detail } }
        }
      end
      result
    end

    def find_jd_review
      reviews = JdReview.where(tenant_id: @command.tenant_id)
      if @payload["jd_id"].present?
        reviews = reviews.where(jd_id: @payload["jd_id"].to_s)
      elsif @payload["job_id"].present?
        job_id = @payload["job_id"].to_s
        reviews = reviews.where("job_id = :job_id OR jd_id = :job_id", job_id: job_id)
      elsif @payload["role"].present?
        reviews = reviews.where(role: @payload["role"])
      else
        return
      end
      if @payload["jd_version"].present?
        raw_version = @payload["jd_version"]
        unless raw_version.is_a?(Integer) || raw_version.is_a?(String)
          raise ArgumentError, "jd_version must be an integer"
        end
        version = raw_version.is_a?(Integer) ? raw_version : Integer(raw_version, 10)
        reviews = reviews.where(jd_version: version)
      end
      reviews.order(last_reviewed_at: :desc, review_id: :desc).first
    rescue ArgumentError, TypeError
      nil
    end

    def open_employment(person_id)
      Employment.where(
        tenant_id: @command.tenant_id,
        person_id: person_id,
        effective_to: nil
      ).order(effective_from: :desc).first
    end

    def close_versions!(scope, effective)
      open_versions = scope.where(effective_to: nil)
      earliest_start = open_versions.minimum(:effective_from)
      if earliest_start && Date.iso8601(earliest_start.to_s) > Date.iso8601(effective)
        raise ArgumentError, "effective_from must not be before the current version"
      end

      open_versions.update_all(effective_to: effective)
    end

    def require_fields!(*fields)
      missing = fields.select { |field| @payload[field].nil? || @payload[field] == "" }
      return if missing.empty?

      raise ArgumentError, "Missing required field(s): #{missing.join(', ')}"
    end

    def parse_date(value, field_name)
      return if value.nil?
      raise ArgumentError, "#{field_name} must be YYYY-MM-DD" unless value.is_a?(String)

      Date.iso8601(value).iso8601
    rescue Date::Error
      raise ArgumentError, "#{field_name} must be YYYY-MM-DD"
    end

    def parse_amount(value, field_name)
      amount = BigDecimal(value.to_s.delete(",").delete("$").strip)
      unless amount.finite? && amount >= 0 && amount <= BigDecimal("1000000000")
        raise ArgumentError
      end

      format("%.2f", amount.round(2, BigDecimal::ROUND_HALF_UP))
    rescue ArgumentError, TypeError
      raise ArgumentError, "#{field_name} must be a valid pay amount"
    end

    def validate_reason_code!(reason_code)
      unless reason_code.is_a?(String) && reason_code.match?(/\A[A-Za-z0-9][A-Za-z0-9_-]{0,63}\z/)
        raise ArgumentError, "reason_code must be 1-64 letters, digits, '_' or '-'"
      end
    end

    def new_id(prefix)
      "#{prefix}#{SecureRandom.hex(6)}"
    end
  end
end
