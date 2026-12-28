class LegacySession < ApplicationRecord
  self.primary_key = "token_hash"
end
