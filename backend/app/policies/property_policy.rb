class PropertyPolicy < ApplicationPolicy
  def index?
    user.present?
  end

  def show?
    return true if user.super_admin?
    return manages_property?(record.id) if user.property_admin?

    TenantContext.with_rls_bypass { user.occupancies.exists?(property_id: record.id) }
  end

  def create?
    user.super_admin?
  end

  def update?
    user.super_admin? || manages_property?(record.id)
  end

  class Scope < Scope
    def resolve
      if user.super_admin?
        scope.all
      elsif user.property_admin?
        scope.joins(:property_admins).where(property_admins: { user_id: user.id, active: true })
      else
        prop_ids = TenantContext.with_rls_bypass { user.occupancies.pluck(:property_id) }
        scope.where(id: prop_ids)
      end
    end
  end
end
