class PaymentPolicy < ApplicationPolicy
  def index?
    user.property_admin? || user.primary_resident?
  end

  def show?
    manages_property?(record.property_id) ||
      (user.primary_resident? && record.submitted_by_id == user.id)
  end

  def create?
    owns_occupancy?(record.occupancy) && record.occupancy.status == "active"
  end

  def verify?
    manages_property?(record.property_id)
  end

  def reject?
    manages_property?(record.property_id)
  end

  def evidence?
    show?
  end

  class Scope < Scope
    def resolve
      if user.property_admin?
        scope.where(property_id: user.property_admins.active.select(:property_id))
      elsif user.primary_resident?
        scope.where(submitted_by_id: user.id)
      else
        scope.none
      end
    end
  end
end
