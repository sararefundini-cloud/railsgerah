class IntegrityAuditEvent < ApplicationRecord
  self.primary_key = "event_id"

  before_update :prevent_mutation
  before_destroy :prevent_mutation

  private

  def prevent_mutation
    raise ActiveRecord::ReadOnlyRecord, "Integrity audit events are append-only"
  end
end
