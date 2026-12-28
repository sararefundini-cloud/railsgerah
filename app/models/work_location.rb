class WorkLocation < ApplicationRecord
  include EffectiveDated

  self.table_name = "work_locations_v2"
  self.primary_key = "location_id"
end
