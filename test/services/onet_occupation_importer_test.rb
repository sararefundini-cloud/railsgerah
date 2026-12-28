require "test_helper"
require "tempfile"

class OnetOccupationImporterTest < ActiveSupport::TestCase
  HEADER = "O*NET-SOC Code,Title,Description\n"

  test "imports occupation references and updates matching codes on re-import" do
    imported = import_csv(
      HEADER + "11-1011.00,Chief Executives,Direct operations of an organization.\n",
      version: "O*NET 31.0"
    )

    assert_equal 1, imported
    occupation = OccupationReference.find("11-1011.00")
    assert_equal "Chief Executives", occupation.title
    assert_equal "O*NET 31.0", occupation.source_version

    imported = import_csv(
      HEADER + "11-1011.00,Chief Executive,Lead the organization.\n",
      version: "O*NET refreshed"
    )

    assert_equal 1, imported
    assert_equal 1, OccupationReference.count
    assert_equal "Chief Executive", occupation.reload.title
    assert_equal "Lead the organization.", occupation.description
    assert_equal "O*NET refreshed", occupation.source_version
  end

  test "rejects invalid rows without partially importing the file" do
    csv = HEADER + "11-1011.00,Chief Executives,Valid row.\n" \
      "too-long-code-which-is-not-valid,Other,Invalid row.\n"

    error = assert_raises(ArgumentError) { import_csv(csv) }

    assert_includes error.message, "Invalid O*NET occupation row"
    assert_empty OccupationReference.all
  end

  test "rejects files that do not have the O*NET required headers" do
    error = assert_raises(ArgumentError) { import_csv("code,title,description\n") }

    assert_includes error.message, "O*NET-SOC Code"
  end

  private

  def import_csv(csv, version: "O*NET 31.0")
    Tempfile.create(["onet", ".csv"]) do |file|
      file.write(csv)
      file.rewind
      OnetOccupationImporter.call(file: file, source_version: version)
    end
  end
end
