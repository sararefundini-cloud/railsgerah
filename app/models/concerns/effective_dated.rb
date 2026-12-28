module EffectiveDated
  extend ActiveSupport::Concern

  included do
    validates :effective_from, presence: true
    validate :effective_to_is_not_before_effective_from
  end

  private

  def effective_to_is_not_before_effective_from
    return if effective_from.blank? || effective_to.blank?
    return unless effective_to < effective_from

    errors.add(:effective_to, "must be on or after effective_from")
  end
end
