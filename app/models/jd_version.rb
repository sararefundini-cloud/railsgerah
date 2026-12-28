class JdVersion < ApplicationRecord
  belongs_to :job_description

  validates :version, numericality: { only_integer: true, greater_than: 0 }
  validates :summary, :duties, :qualifications, :status, :author, presence: true
end
