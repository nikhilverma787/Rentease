class DocumentRequestPolicy < ApplicationPolicy
  def index?
    user.property_admin? || user.primary_resident?
  end

  def show?
    manages_property?(record.property_id) || owns_occupancy?(record.occupancy)
  end

  def submit?
    owns_occupancy?(record.occupancy) && record.occupancy.status == "active"
  end

  def waive?
    manages_property?(record.property_id)
  end

  class Scope < Scope
    def resolve
      if user.property_admin?
        scope.where(property_id: user.property_admins.active.select(:property_id))
      elsif user.primary_resident?
        scope.where(occupancy_id: user.occupancies.select(:id))
      else
        scope.none
      end
    end
  end
end
