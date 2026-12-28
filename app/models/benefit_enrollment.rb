class BenefitEnrollment < ApplicationRecord
  include EffectiveDated

  self.primary_key = "enrollment_id"
end
