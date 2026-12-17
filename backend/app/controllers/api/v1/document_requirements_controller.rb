module Api
  module V1
    class DocumentRequirementsController < ApplicationController
      around_action :with_tenant_context

      def index
        reqs = policy_scope(DocumentRequirement).order(created_at: :desc)
        reqs = reqs.where(status: params[:status]) if params[:status].present?
        render_success(reqs.map { |r| serialize_requirement(r) })
      end

      def create
        authorize DocumentRequirement.new(property: current_property)
        requirement = Documents::CreateRequirementService.call(
          actor: current_user,
          property: current_property,
          params: requirement_params,
          request_id: request.request_id,
          ip_address: request.remote_ip
        )
        render_success(serialize_requirement(requirement), status: :created)
      end

      def update
        requirement = policy_scope(DocumentRequirement).find(params[:id])
        authorize requirement
        requirement.update!(update_requirement_params)
        Documents::GenerateRequestsService.call_for_requirement!(requirement: requirement) if requirement.status == "active"

        AuditLogger.log!(
          actor: current_user,
          property_id: current_property.id,
          action: "document_requirement_updated",
          resource_type: "DocumentRequirement",
          resource_id: requirement.id,
          request_id: request.request_id,
          ip_address: request.remote_ip
        )

        render_success(serialize_requirement(requirement))
      end

      def deactivate
        requirement = policy_scope(DocumentRequirement).find(params[:id])
        authorize requirement, :deactivate?
        new_status = params[:archive].present? ? "archived" : "inactive"
        requirement.update!(status: new_status)

        AuditLogger.log!(
          actor: current_user,
          property_id: current_property.id,
          action: "document_requirement_#{new_status}",
          resource_type: "DocumentRequirement",
          resource_id: requirement.id,
          request_id: request.request_id,
          ip_address: request.remote_ip
        )

        render_success(serialize_requirement(requirement))
      end

      private

      def requirement_params
        params.require(:document_requirement).permit(
          :name, :description, :target_type, :required, :review_required, :deadline,
          :renewal_interval_days, :max_file_size_bytes, :applicable_occupancy_status, :status,
          allowed_formats: [], applicable_unit_types: [], applicable_unit_ids: []
        )
      end

      def update_requirement_params
        params.require(:document_requirement).permit(
          :name, :description, :required, :review_required, :deadline,
          :renewal_interval_days, :max_file_size_bytes, :applicable_occupancy_status, :status,
          allowed_formats: [], applicable_unit_types: [], applicable_unit_ids: []
        )
      end

      def serialize_requirement(r)
        {
          id: r.id,
          property_id: r.property_id,
          name: r.name,
          description: r.description,
          target_type: r.target_type,
          required: r.required,
          review_required: r.review_required,
          deadline: r.deadline&.iso8601,
          renewal_interval_days: r.renewal_interval_days,
          allowed_formats: r.allowed_formats,
          max_file_size_bytes: r.max_file_size_bytes,
          applicable_unit_types: r.applicable_unit_types,
          applicable_unit_ids: r.applicable_unit_ids,
          applicable_occupancy_status: r.applicable_occupancy_status,
          status: r.status,
          created_at: r.created_at.iso8601
        }
      end
    end
  end
end
