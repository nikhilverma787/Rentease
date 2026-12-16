class FamilyMemberPolicy < ApplicationPolicy
  def index?
    user.property_admin? || user.primary_resident?
  end

  def show?
    manages_property?(record.property_id) || owns_occupancy?(record.occupancy)
  end

  def create?
    return true if manages_property?(record.property_id)

    owns_occupancy?(record.occupancy) && record.occupancy.status == "active"
  end

  def update?
    return true if manages_property?(record.property_id)

    owns_occupancy?(record.occupancy) && record.occupancy.status == "active"
  end

  class Scope < Scope
    def resolve
      if user.property_admin?
        scope.where(property_id: user.property_admins.active.select(:property_id))
      elsif user.primary_resident?
        scope.where(primary_resident_id: user.id)
      else
        scope.none
      end
    end
  end
end
