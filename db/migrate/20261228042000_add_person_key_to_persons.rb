class AddPersonKeyToPersons < ActiveRecord::Migration[8.0]
  def change
    add_column :persons, :person_key, :string
    add_index :persons, %i[tenant_id person_key], unique: true,
      name: "idx_persons_tenant_person_key"
  end
end
