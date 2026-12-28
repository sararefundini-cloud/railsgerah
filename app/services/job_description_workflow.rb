class JobDescriptionWorkflow
  EDITOR_ROLES = %w[hr_staff admin].freeze
  REVIEWER_ROLES = %w[approver admin].freeze
  MAX_TEXT_LENGTH = 5_000

  def self.create!(attributes:, tenant_id:, actor_id:, actor_role:)
    new.create!(
      attributes: attributes,
      tenant_id: tenant_id,
      actor_id: actor_id,
      actor_role: actor_role
    )
  end

  def self.revise!(job_description:, attributes:, actor_id:, actor_role:)
    new.revise!(
      job_description: job_description,
      attributes: attributes,
      actor_id: actor_id,
      actor_role: actor_role
    )
  end

  def self.approve!(job_description:, reviewer_id:, reviewer_role:)
    new.approve!(
      job_description: job_description,
      reviewer_id: reviewer_id,
      reviewer_role: reviewer_role
    )
  end

  def create!(attributes:, tenant_id:, actor_id:, actor_role:)
    authorize_editor!(actor_id, actor_role)
    tenant_id = required_text(tenant_id, "tenant_id", maximum: 100)
    attributes = attributes.to_h.stringify_keys
    occupation = find_occupation(attributes["occupation_code"])
    job_title = optional_text(attributes["job_title"], "job_title", maximum: 200) || occupation&.title
    job_title = required_text(job_title, "job_title", maximum: 200)
    department = required_text(attributes["department"], "department", maximum: 200)
    version_attributes = version_fields(attributes)

    JobDescription.transaction do
      job = JobDescription.create!(
        tenant_id: tenant_id,
        occupation_code: occupation&.code,
        job_title: job_title,
        department: department,
        created_by: actor_id
      )
      version = job.jd_versions.create!(
        version_attributes.merge(version: 1, status: "Draft", author: actor_id)
      )
      record_audit(job, actor_id, "job_description_draft_created", "Draft version 1 created")
      [job, version]
    end
  end

  def revise!(job_description:, attributes:, actor_id:, actor_role:)
    authorize_editor!(actor_id, actor_role)
    attributes = attributes.to_h.stringify_keys
    version_attributes = version_fields(attributes)

    JobDescription.transaction do
      latest = job_description.jd_versions.order(version: :desc).first
      raise ArgumentError, "Job description has no version to revise" unless latest
      raise ArgumentError, "A draft version is already awaiting review" if latest.status == "Draft"

      version = job_description.jd_versions.create!(
        version_attributes.merge(version: latest.version + 1, status: "Draft", author: actor_id)
      )
      record_audit(
        job_description,
        actor_id,
        "job_description_version_created",
        "Draft version #{version.version} created"
      )
      version
    end
  end

  def approve!(job_description:, reviewer_id:, reviewer_role:)
    reviewer_id = required_text(reviewer_id, "reviewer_id", maximum: 100)
    unless REVIEWER_ROLES.include?(reviewer_role)
      raise ArgumentError, "Role '#{reviewer_role}' cannot approve job descriptions"
    end

    JobDescription.transaction do
      version = job_description.jd_versions.order(version: :desc).first
      raise ArgumentError, "No job-description version is awaiting review" unless version&.status == "Draft"
      if version.author.casecmp?(reviewer_id)
        raise ArgumentError, "The author cannot approve their own job description"
      end

      reviewed_at = Time.current
      version.update!(status: "Approved", approved_by: reviewer_id, approved_at: reviewed_at)
      Mutations::RecordJdReview.call(
        {
          jd_id: job_description.id.to_s,
          job_id: job_description.id.to_s,
          role: job_description.job_title,
          jd_version: version.version,
          job_level: version.job_level,
          status: "ACTIVE",
          source_event: "jd_library_approval",
          reviewed_by: reviewer_id,
          last_reviewed_at: reviewed_at.iso8601
        },
        tenant_id: job_description.tenant_id,
        actor_id: reviewer_id
      )
      record_audit(
        job_description,
        reviewer_id,
        "job_description_approved",
        "Version #{version.version} approved and recorded as an active JD review"
      )
      version
    end
  end

  private

  def authorize_editor!(actor_id, actor_role)
    required_text(actor_id, "actor_id", maximum: 100)
    unless EDITOR_ROLES.include?(actor_role)
      raise ArgumentError, "Role '#{actor_role}' cannot create or revise job descriptions"
    end
  end

  def find_occupation(code)
    return if code.blank?

    OccupationReference.find_by!(code: code)
  rescue ActiveRecord::RecordNotFound
    raise ArgumentError, "Unknown O*NET occupation code"
  end

  def version_fields(attributes)
    {
      summary: required_text(attributes["summary"], "summary", maximum: MAX_TEXT_LENGTH),
      duties: required_text(attributes["duties"], "duties", maximum: MAX_TEXT_LENGTH),
      qualifications: required_text(attributes["qualifications"], "qualifications", maximum: MAX_TEXT_LENGTH),
      job_level: optional_text(attributes["job_level"], "job_level", maximum: 100)
    }
  end

  def record_audit(job_description, actor_id, action, detail)
    IntegrityAuditEvent.create!(
      event_id: "int_#{SecureRandom.hex(6)}",
      operation_id: "jd_#{job_description.id}",
      tenant_id: job_description.tenant_id,
      actor_id: actor_id,
      action: action,
      detail: detail,
      recorded_at: Time.current
    )
  end

  def required_text(value, field, maximum:)
    text = optional_text(value, field, maximum: maximum)
    raise ArgumentError, "#{field} is required (maximum #{maximum} characters)" unless text

    text
  end

  def optional_text(value, field, maximum:)
    return if value.nil?
    raise ArgumentError, "#{field} must be text" unless value.is_a?(String)

    text = value.strip
    return if text.empty?
    raise ArgumentError, "#{field} exceeds #{maximum} characters" if text.length > maximum

    text
  end
end
