class AddTenantAndJobLevelToJobLibrary < ActiveRecord::Migration[8.0]
  def change
    add_column :job_descriptions, :tenant_id, :string, null: false, default: "demo-co"
    add_column :jd_versions, :job_level, :string
    add_index :job_descriptions, %i[tenant_id id]
  end
end
