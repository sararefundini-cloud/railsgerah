class Person < ApplicationRecord
  self.table_name = "persons"
  self.primary_key = "person_id"

  has_many :employments, foreign_key: :person_id, primary_key: :person_id

  validates :tenant_id, :legal_name, presence: true
  validates :person_key, uniqueness: { scope: :tenant_id }, allow_nil: true
end
