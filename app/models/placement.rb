class Placement < ApplicationRecord
  include EffectiveDated

  self.primary_key = "placement_id"
end
