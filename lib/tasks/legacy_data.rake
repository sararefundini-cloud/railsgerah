namespace :db do
  desc "Import canonical and legacy Gerah HRIS data from the legacy SQLite database"
  task import_legacy: :environment do
    source_path = ENV.fetch("LEGACY_DB") do
      abort "Set LEGACY_DB to the path of the legacy SQLite database."
    end

    result = LegacyDataImporter.new(source_path).import!
    result.counts.each { |table, count| puts "#{table}: #{count} imported" }
    if result.missing_tables.any?
      puts "Canonical tables absent from source: #{result.missing_tables.join(', ')}"
    end
    if result.unmapped_tables.any?
      puts "Source tables not imported in this pass: #{result.unmapped_tables.join(', ')}"
    end
  end
end
