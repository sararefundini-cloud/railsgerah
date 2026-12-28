class OrgUnit < ApplicationRecord
  self.primary_key = "org_unit_id"

  validates :tenant_id, :name, presence: true
end
