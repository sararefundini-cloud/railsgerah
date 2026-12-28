require "sqlite3"

class LegacyDataImporter
  ImportResult = Struct.new(:counts, :missing_tables, :unmapped_tables, keyword_init: true)

  CANONICAL_TABLES = %w[
    persons
    positions
    org_units
    employments
    placements
    compensations
    work_locations_v2
    benefit_enrollments
    scheduled_leaves
    jd_reviews
    role_evolution_versions
    applied_operations
    audit_events
    pending_commands
  ].freeze

  LEGACY_TABLE_MAP = {
    "employees" => "legacy_employees",
    "work_location" => "legacy_work_locations",
    "findings" => "legacy_findings",
    "events" => "legacy_events",
    "payroll_runs" => "legacy_payroll_runs",
    "benefit_cases" => "legacy_benefit_cases",
    "benefit_case_events" => "legacy_benefit_case_events",
    "performance_records" => "legacy_performance_records",
    "termination_reviews" => "legacy_termination_reviews",
    "employee_versions" => "legacy_employee_versions",
    "exceptions" => "legacy_exceptions",
    "exception_events" => "legacy_exception_events",
    "occupation_reference" => "legacy_occupation_references",
    "job_descriptions" => "legacy_job_descriptions",
    "jd_versions" => "legacy_jd_versions",
    "wage_references" => "legacy_wage_references",
    "users" => "legacy_users",
    "sessions" => "legacy_sessions",
    "requests" => "legacy_requests",
    "request_tasks" => "legacy_request_tasks",
    "pay_jd_checks" => "legacy_pay_jd_checks"
  }.freeze

  TABLES = (CANONICAL_TABLES + LEGACY_TABLE_MAP.keys).freeze

  def initialize(source_path)
    @source_path = File.expand_path(source_path)
  end

  def import!
    raise ArgumentError, "Legacy database not found: #{@source_path}" unless File.file?(@source_path)
    raise ArgumentError, "Source database must be separate from the Rails database" if same_database?

    source = SQLite3::Database.new(@source_path, readonly: true)
    source.results_as_hash = false

    ActiveRecord::Base.transaction do
      import_tables(source)
    end
  ensure
    source&.close
  end

  private

  def import_tables(source)
    existing_tables = source.execute(
      "SELECT name FROM sqlite_master WHERE type = 'table'"
    ).flatten
    canonical_tables = existing_tables & TABLES
    raise ArgumentError, "No canonical Gerah tables found in the source database" if canonical_tables.empty?

    target_connection = ActiveRecord::Base.connection
    target_tables = target_connection.tables
    imported_counts = {}
    missing_tables = CANONICAL_TABLES - existing_tables

    (CANONICAL_TABLES + LEGACY_TABLE_MAP.keys).each do |source_table|
      next unless existing_tables.include?(source_table)

      target_table = LEGACY_TABLE_MAP.fetch(source_table, source_table)
      raise "Target table is missing: #{target_table}" unless target_tables.include?(target_table)

      source_columns, *rows = source.execute2("SELECT * FROM #{source_table}")
      target_columns = target_connection.columns(target_table).map(&:name)
      unsupported_columns = source_columns - target_columns
      unless unsupported_columns.empty?
        raise "Cannot import #{source_table}; target schema lacks columns: #{unsupported_columns.join(', ')}"
      end

      quoted_table = target_connection.quote_table_name(target_table)
      quoted_columns = source_columns.map { |column| target_connection.quote_column_name(column) }.join(", ")
      placeholders = source_columns.map { "?" }.join(", ")
      insert_sql = "INSERT INTO #{quoted_table} (#{quoted_columns}) VALUES (#{placeholders})"

      rows.each do |row|
        binds = row.map { |value| ActiveRecord::Relation::QueryAttribute.new("legacy", value, ActiveRecord::Type::Value.new) }
        target_connection.exec_insert(insert_sql, "LegacyDataImporter", binds)
      end

      imported_counts[source_table] = rows.length
    end

    unmapped_tables = (existing_tables - TABLES).reject { |table| table.start_with?("sqlite_") }
    ImportResult.new(
      counts: imported_counts,
      missing_tables: missing_tables,
      unmapped_tables: unmapped_tables
    )
  end

  def same_database?
    target_path = ActiveRecord::Base.connection_db_config.database
    target_path = Rails.root.join(target_path).to_s unless Pathname.new(target_path).absolute?
    File.expand_path(target_path) == @source_path
  end
end
