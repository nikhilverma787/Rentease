class BillingPolicy < ApplicationPolicy
  def index?
    user.property_admin? || user.primary_resident?
  end

  def show?
    manages_property?(record.property_id) ||
      (user.primary_resident? && record.primary_resident_id == user.id)
  end

  def create?
    manages_property?(record.property_id)
  end

  def update?
    manages_property?(record.property_id) && record.status == "draft"
  end

  def issue?
    manages_property?(record.property_id)
  end

  def adjust?
    manages_property?(record.property_id)
  end

  def void?
    manages_property?(record.property_id)
  end

  class Scope < Scope
    def resolve
      if user.property_admin?
        scope.where(property_id: user.property_admins.active.select(:property_id))
      elsif user.primary_resident?
        scope.where(primary_resident_id: user.id).where.not(status: "draft")
      else
        scope.none
      end
    end
  end
end
