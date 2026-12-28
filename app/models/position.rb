class Position < ApplicationRecord
  self.primary_key = "position_id"

  validates :tenant_id, :title, presence: true
end
