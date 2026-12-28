class AuditEvent < ApplicationRecord
  self.primary_key = "event_id"

  belongs_to :applied_operation, foreign_key: :operation_id, primary_key: :operation_id

  before_update :prevent_mutation
  before_destroy :prevent_mutation

  private

  def prevent_mutation
    raise ActiveRecord::ReadOnlyRecord, "Audit events are append-only"
  end
end
