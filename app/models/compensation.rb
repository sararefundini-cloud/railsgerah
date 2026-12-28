class Compensation < ApplicationRecord
  include EffectiveDated

  self.primary_key = "compensation_id"
end
