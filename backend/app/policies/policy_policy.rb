class PolicyPolicy < ApplicationPolicy
  def index?
    user.property_admin? || user.primary_resident?
  end

  def show?
    return true if manages_property?(record.property_id)

    record.status == "published" && user.occupancies.exists?(property_id: record.property_id)
  end

  def create?
    manages_property?(record.property_id)
  end

  def update?
    manages_property?(record.property_id)
  end

  def publish?
    manages_property?(record.property_id)
  end

  def archive?
    manages_property?(record.property_id)
  end

  def versions?
    show?
  end

  def acknowledge?
    record.status == "published" && user.occupancies.active.exists?(property_id: record.property_id)
  end

  class Scope < Scope
    def resolve
      if user.property_admin?
        scope.where(property_id: user.property_admins.active.select(:property_id))
      elsif user.primary_resident?
        scope.where(status: "published", property_id: user.occupancies.select(:property_id))
      else
        scope.none
      end
    end
  end
end
