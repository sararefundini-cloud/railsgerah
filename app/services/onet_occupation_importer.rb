require "csv"

class OnetOccupationImporter
  MAX_BYTES = 500_000
  MAX_ROWS = 10_000
  MAX_CODE_LENGTH = 20
  MAX_TITLE_LENGTH = 150
  MAX_DESCRIPTION_LENGTH = 2_000
  REQUIRED_HEADERS = ["O*NET-SOC Code", "Title", "Description"].freeze

  def self.call(file:, source_version:)
    new(file: file, source_version: source_version).call
  end

  def initialize(file:, source_version:)
    @file = file
    @source_version = source_version.to_s.strip
  end

  def call
    validate_source_version!
    contents = read_contents
    rows = parse_rows(contents)

    raise ArgumentError, "O*NET CSV contains no occupation records" if rows.empty?
    raise ArgumentError, "O*NET CSV contains too many rows (maximum #{MAX_ROWS})" if rows.length > MAX_ROWS

    now = Time.current
    imported = 0
    ActiveRecord::Base.transaction do
      rows.each do |row|
        code = field(row, "O*NET-SOC Code")
        title = field(row, "Title")
        description = field(row, "Description")
        validate_record!(code, title, description)

        reference = OccupationReference.find_or_initialize_by(code: code)
        reference.assign_attributes(
          title: title,
          description: description,
          source_version: @source_version,
          imported_at: now
        )
        reference.save!
        imported += 1
      end
    end
    imported
  rescue CSV::MalformedCSVError => error
    raise ArgumentError, "Invalid O*NET CSV: #{error.message}"
  end

  private

  def validate_source_version!
    unless @source_version.present? && @source_version.length <= 64
      raise ArgumentError, "Source version is required (maximum 64 characters)"
    end
  end

  def read_contents
    unless @file.respond_to?(:read) && @file.respond_to?(:size)
      raise ArgumentError, "Choose an O*NET CSV file to import"
    end
    raise ArgumentError, "O*NET CSV must be no larger than 500 KB" if @file.size > MAX_BYTES

    @file.rewind if @file.respond_to?(:rewind)
    contents = @file.read
    raise ArgumentError, "O*NET CSV must be UTF-8 text" unless contents.valid_encoding?

    contents.delete_prefix("\uFEFF")
  end

  def parse_rows(contents)
    csv = CSV.parse(contents, headers: true, return_headers: false)
    headers = csv.headers || []
    missing = REQUIRED_HEADERS - headers
    raise ArgumentError, "Expected O*NET CSV columns: #{missing.join(', ')}" if missing.any?

    csv.each.to_a
  end

  def field(row, name)
    value = row[name]
    value.is_a?(String) ? value.strip : ""
  end

  def validate_record!(code, title, description)
    if code.blank? || code.length > MAX_CODE_LENGTH ||
        title.blank? || title.length > MAX_TITLE_LENGTH ||
        description.length > MAX_DESCRIPTION_LENGTH
      raise ArgumentError, "Invalid O*NET occupation row for code '#{code}'"
    end
  end
end
