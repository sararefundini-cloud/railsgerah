require "test_helper"
require "tmpdir"

class LegacyDataImporterTest < ActiveSupport::TestCase
  test "imports canonical rows and preserves their ids and tenant" do
    Dir.mktmpdir do |directory|
      source_path = File.join(directory, "legacy.sqlite3")
      source = SQLite3::Database.new(source_path)
      source.execute(<<~SQL)
        CREATE TABLE persons (
          person_id TEXT PRIMARY KEY,
          tenant_id TEXT NOT NULL,
          legal_name TEXT NOT NULL,
          preferred_name TEXT,
          created_at TEXT NOT NULL
        )
      SQL
      source.execute(
        "INSERT INTO persons VALUES (?, ?, ?, ?, ?)",
        ["person_123", "tenant_a", "Example Person", "Example", "2026-01-02T03:04:05+00:00"]
      )
      source.close

      imported = LegacyDataImporter.new(source_path).import!
      person = Person.find("person_123")

      assert_equal 1, imported.counts.fetch("persons")
      assert_equal "tenant_a", person.tenant_id
      assert_equal "Example Person", person.legal_name
      assert_empty imported.unmapped_tables
    end
  end

  test "rejects a source database that contains columns the target cannot preserve" do
    Dir.mktmpdir do |directory|
      source_path = File.join(directory, "legacy.sqlite3")
      source = SQLite3::Database.new(source_path)
      source.execute(<<~SQL)
        CREATE TABLE persons (
          person_id TEXT PRIMARY KEY,
          tenant_id TEXT NOT NULL,
          legal_name TEXT NOT NULL,
          preferred_name TEXT,
          created_at TEXT NOT NULL,
          old_private_field TEXT
        )
      SQL
      source.close

      error = assert_raises(RuntimeError) { LegacyDataImporter.new(source_path).import! }
      assert_includes error.message, "old_private_field"
    end
  end

  test "audit events cannot be updated or deleted" do
    operation = AppliedOperation.create!(
      operation_id: "op_test_1",
      tenant_id: "tenant_a",
      applied_at: Time.current,
      op: "hire_employee",
      actor_id: "test_user"
    )
    event = AuditEvent.create!(
      event_id: "evt_test_1",
      operation_id: operation.operation_id,
      tenant_id: "tenant_a",
      op: "hire_employee",
      actor_id: "test_user",
      entity_type: "Person",
      entity_id: "person_test_1",
      recorded_at: Time.current,
      schema_version: "1.0"
    )

    assert_raises(ActiveRecord::ReadOnlyRecord) { event.update!(detail: "changed") }
    assert_raises(ActiveRecord::StatementInvalid) { AuditEvent.where(event_id: event.event_id).delete_all }
  end

  test "reports source tables outside this first canonical import pass" do
    Dir.mktmpdir do |directory|
      source_path = File.join(directory, "legacy.sqlite3")
      source = SQLite3::Database.new(source_path)
      source.execute("CREATE TABLE persons (person_id TEXT, legal_name TEXT, created_at TEXT)")
      source.execute("CREATE TABLE employees (id TEXT PRIMARY KEY, name TEXT)")
      source.close

      result = LegacyDataImporter.new(source_path).import!

      assert_equal ["employees"], result.unmapped_tables
    end
  end
end
