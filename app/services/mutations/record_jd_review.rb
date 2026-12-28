module Mutations
  class RecordJdReview
    ALLOWED_STATUSES = %w[ACTIVE INACTIVE Draft Approved].freeze

    def self.call(review, tenant_id:, actor_id:)
      new(review, tenant_id: tenant_id, actor_id: actor_id).call
    end

    def initialize(review, tenant_id:, actor_id:)
      raise ArgumentError, "JD review must be an object" unless review.is_a?(Hash)

      @review = review.deep_stringify_keys
      @tenant_id = required_text(tenant_id, "tenant_id")
      @actor_id = required_text(actor_id, "actor_id")
    end

    def call
      jd_id = @review["jd_id"]
      job_id = @review["job_id"]&.to_s
      jd_id = job_id if jd_id.blank? && job_id.present?
      unless jd_id.is_a?(String) || jd_id.is_a?(Integer)
        raise ArgumentError, "jd_id or job_id is required"
      end
      jd_id = jd_id.to_s.strip
      raise ArgumentError, "jd_id or job_id is required" if jd_id.empty?

      jd_version = @review["jd_version"]
      unless jd_version.is_a?(Integer) && jd_version.positive?
        raise ArgumentError, "jd_version must be a positive integer"
      end
      role = optional_text(@review["role"], "role", maximum: 200)
      job_id = optional_text(job_id, "job_id", maximum: 100)
      status = @review["status"]
      unless ALLOWED_STATUSES.include?(status)
        raise ArgumentError, "status must be ACTIVE, INACTIVE, Draft, or Approved"
      end
      status = status.upcase
      reviewed_by = optional_text(@review["reviewed_by"], "reviewed_by") || @actor_id
      last_reviewed_at = parse_reviewed_at(@review["last_reviewed_at"])
      source_event = optional_text(@review["source_event"], "source_event")
      job_level = optional_text(@review["job_level"], "job_level", maximum: 100)

      ActiveRecord::Base.transaction do
        review = JdReview.create!(
          tenant_id: @tenant_id,
          jd_id: jd_id,
          job_id: job_id,
          role: role,
          jd_version: jd_version,
          job_level: job_level,
          status: status,
          source_event: source_event,
          last_reviewed_at: last_reviewed_at,
          reviewed_by: reviewed_by
        )
        evolution_version = record_role_evolution!(
          jd_id: jd_id,
          job_id: job_id,
          role: role,
          jd_version: jd_version,
          job_level: job_level,
          status: status,
          source_event: source_event,
          reviewed_by: reviewed_by,
          recorded_at: last_reviewed_at
        )

        {
          jd_id: jd_id,
          job_id: job_id,
          role: role,
          jd_version: jd_version,
          job_level: job_level,
          status: status,
          source_event: source_event,
          last_reviewed_at: last_reviewed_at,
          reviewed_by: reviewed_by,
          role_evolution_version: evolution_version
        }
      end
    end

    private

    def record_role_evolution!(jd_id:, job_id:, role:, jd_version:, job_level:, status:,
      source_event:, reviewed_by:, recorded_at:)
      role_key = role.present? ? "role:#{role}" : ("job:#{job_id}" if job_id.present?)
      return unless role_key

      previous = RoleEvolutionVersion.where(
        tenant_id: @tenant_id,
        role_key: role_key
      ).order(version: :desc).first
      snapshot = [jd_id, jd_version, job_level, status]
      if previous && [previous.jd_id, previous.jd_version, previous.job_level, previous.status] == snapshot
        return previous.version
      end

      version = previous ? previous.version + 1 : 1
      RoleEvolutionVersion.create!(
        tenant_id: @tenant_id,
        role_key: role_key,
        role: role,
        job_id: job_id,
        version: version,
        jd_id: jd_id,
        jd_version: jd_version,
        job_level: job_level,
        status: status,
        source_event: source_event,
        recorded_at: recorded_at,
        recorded_by: reviewed_by
      )
      version
    end

    def parse_reviewed_at(value)
      return Time.current if value.blank?

      parsed = value.is_a?(Time) ? value : Time.zone.parse(value.to_s)
      raise ArgumentError, "last_reviewed_at is required" unless parsed

      parsed
    rescue ArgumentError
      raise ArgumentError, "last_reviewed_at is required"
    end

    def required_text(value, field)
      text = optional_text(value, field)
      raise ArgumentError, "#{field} is required" unless text

      text
    end

    def optional_text(value, field, maximum: nil)
      return if value.nil?
      raise ArgumentError, "#{field} must be text" unless value.is_a?(String)

      text = value.strip
      if text.empty? || (maximum && text.length > maximum)
        raise ArgumentError, "#{field} must be 1-#{maximum} characters" if maximum
        raise ArgumentError, "#{field} must be non-empty text"
      end
      text
    end
  end
end
