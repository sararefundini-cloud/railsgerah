require "test_helper"

class EffectiveDatedTest < ActiveSupport::TestCase
  test "rejects a version that ends before it starts" do
    placement = Placement.new(
      effective_from: Date.new(2026, 1, 2),
      effective_to: Date.new(2026, 1, 1)
    )

    assert_not placement.valid?
    assert_includes placement.errors[:effective_to], "must be on or after effective_from"
  end
end
