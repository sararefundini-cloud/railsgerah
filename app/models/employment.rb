class Employment < ApplicationRecord
  include EffectiveDated

  self.primary_key = "employment_id"

  belongs_to :person, foreign_key: :person_id, primary_key: :person_id

  validates :tenant_id, :status, :employment_type, presence: true
end
