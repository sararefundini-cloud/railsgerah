require "set"

module Mutations
  class OrgGraph
    def self.validate_reports_to!(tenant_id:, person_id:, manager_id:, as_of:)
      return if manager_id.nil?

      manager = Person.find_by(tenant_id: tenant_id, person_id: manager_id)
      raise ArgumentError, "Manager person_id=#{manager_id} does not exist" unless manager

      current = manager_id
      visited = Set.new
      while current
        if current == person_id || visited.include?(current)
          raise ArgumentError,
            "Setting reports_to=#{manager_id} for person_id=#{person_id} would create a reporting cycle"
        end

        visited << current
        placement = Placement.where(tenant_id: tenant_id, person_id: current)
          .where("effective_from <= ?", as_of)
          .where("effective_to IS NULL OR effective_to > ?", as_of)
          .order(effective_from: :desc)
          .first
        current = placement&.reports_to_person_id
      end
    end
  end
end
