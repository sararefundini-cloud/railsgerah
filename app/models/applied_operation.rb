class AppliedOperation < ApplicationRecord
  self.primary_key = "operation_id"

  before_update :prevent_mutation
  before_destroy :prevent_mutation

  private

  def prevent_mutation
    raise ActiveRecord::ReadOnlyRecord, "Applied operations are append-only"
  end
end
