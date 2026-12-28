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

  test "reports source tables outside the mapped import" do
    Dir.mktmpdir do |directory|
      source_path = File.join(directory, "legacy.sqlite3")
      source = SQLite3::Database.new(source_path)
      source.execute("CREATE TABLE persons (person_id TEXT, legal_name TEXT, created_at TEXT)")
      source.execute("CREATE TABLE employees (id TEXT PRIMARY KEY, name TEXT)")
      source.close

      result = LegacyDataImporter.new(source_path).import!

      assert_empty result.unmapped_tables
    end
  end

  test "imports Gerah legacy workflow and dashboard tables" do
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
        );
      SQL
      source.execute(<<~SQL)
        CREATE TABLE employees (
          id TEXT PRIMARY KEY,
          name TEXT NOT NULL,
          pay_type TEXT NOT NULL,
          rate TEXT NOT NULL,
          termination_date TEXT
        );
      SQL
      source.execute(<<~SQL)
        CREATE TABLE findings (
          id INTEGER PRIMARY KEY,
          severity TEXT,
          check_id TEXT,
          check_name TEXT,
          record_type TEXT,
          record_id TEXT,
          employee_id TEXT,
          department TEXT,
          detected TEXT,
          expected TEXT,
          suggested TEXT,
          status TEXT NOT NULL,
          note TEXT NOT NULL
        );
      SQL
      source.execute(
        "INSERT INTO employees VALUES (?, ?, ?, ?, ?)",
        ["DEMO-001", "Alex Example", "hourly", "25.00", nil]
      )
      source.execute(
        "INSERT INTO findings VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)",
        [1, "High", "C1", "Missing approval", "employee", "DEMO-001",
         "DEMO-001", "HR", "Approval missing", "Approval required",
         "Complete approval", "Open", ""]
      )
      source.close

      result = LegacyDataImporter.new(source_path).import!

      assert_equal 1, result.counts.fetch("employees")
      assert_equal 1, result.counts.fetch("findings")
      assert_equal "Alex Example", LegacyEmployee.find("DEMO-001").name
      assert_equal "Missing approval", LegacyFinding.find(1).check_name
      assert_equal "demo-co", LegacyFinding.find(1).tenant_id
      assert_empty result.unmapped_tables
    end
  end
end
