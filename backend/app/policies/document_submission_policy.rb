class DocumentSubmissionPolicy < ApplicationPolicy
  def show?
    manages_property?(record.property_id) || owns_occupancy?(record.document_request.occupancy)
  end

  def download?
    manages_property?(record.property_id) || owns_occupancy?(record.document_request.occupancy)
  end

  def review?
    manages_property?(record.property_id)
  end

  class Scope < Scope
    def resolve
      if user.property_admin?
        scope.where(property_id: user.property_admins.active.select(:property_id))
      elsif user.primary_resident?
        scope.joins(:document_request).where(document_requests: { occupancy_id: user.occupancies.select(:id) })
      else
        scope.none
      end
    end
  end
end
