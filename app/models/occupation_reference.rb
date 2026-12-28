class OccupationReference < ApplicationRecord
  self.primary_key = "code"

  has_many :job_descriptions, foreign_key: :occupation_code, primary_key: :code,
    inverse_of: :occupation_reference

  validates :code, :title, :source_version, :imported_at, presence: true
end
