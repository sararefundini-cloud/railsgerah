class JobDescription < ApplicationRecord
  belongs_to :occupation_reference, foreign_key: :occupation_code, primary_key: :code,
    optional: true, inverse_of: :job_descriptions
  has_many :jd_versions, dependent: :restrict_with_exception

  validates :tenant_id, :job_title, :department, :created_by, presence: true
end
