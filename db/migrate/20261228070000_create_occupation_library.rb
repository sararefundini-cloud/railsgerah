class CreateOccupationLibrary < ActiveRecord::Migration[8.0]
  def change
    create_table :occupation_references, id: false do |t|
      t.string :code, null: false, primary_key: true
      t.string :title, null: false
      t.text :description, null: false
      t.string :source_version, null: false
      t.datetime :imported_at, null: false
    end

    create_table :job_descriptions do |t|
      t.string :occupation_code
      t.string :job_title, null: false
      t.string :department, null: false
      t.string :created_by, null: false
      t.timestamps
    end
    add_foreign_key :job_descriptions, :occupation_references,
      column: :occupation_code, primary_key: :code

    create_table :jd_versions do |t|
      t.references :job_description, null: false, foreign_key: true
      t.integer :version, null: false
      t.text :summary, null: false
      t.text :duties, null: false
      t.text :qualifications, null: false
      t.string :status, null: false
      t.string :author, null: false
      t.datetime :approved_at
      t.string :approved_by
      t.timestamps
    end
    add_index :jd_versions, %i[job_description_id version], unique: true
  end
end
