module Api
  module V1
    class FamilyMembersController < ApplicationController
      around_action :with_tenant_context

      def index
        members = policy_scope(FamilyMember).includes(occupancy: :unit).order(:id)
        members = members.where(occupancy_id: params[:occupancy_id]) if params[:occupancy_id].present?
        render_success(members.map { |m| serialize_member(m) })
      end

      def create
        occupancy = resolve_target_occupancy
        member = FamilyMember.new(
          family_member_params.merge(
            property: current_property,
            occupancy: occupancy,
            primary_resident: occupancy.primary_resident
          )
        )
        authorize member
        member.save!

        Documents::GenerateRequestsService.call_for_family_member!(family_member: member) if member.active?

        AuditLogger.log!(
          actor: current_user,
          property_id: current_property.id,
          action: "family_member_created",
          resource_type: "FamilyMember",
          resource_id: member.id,
          request_id: request.request_id,
          ip_address: request.remote_ip,
          metadata: { occupancy_id: occupancy.id, relationship: member.relationship }
        )

        render_success(serialize_member(member), status: :created)
      end

      def update
        member = policy_scope(FamilyMember).find(params[:id])
        authorize member
        member.update!(family_member_params)
        Documents::GenerateRequestsService.call_for_family_member!(family_member: member) if member.saved_change_to_active? && member.active?

        AuditLogger.log!(
          actor: current_user,
          property_id: current_property.id,
          action: "family_member_updated",
          resource_type: "FamilyMember",
          resource_id: member.id,
          request_id: request.request_id,
          ip_address: request.remote_ip,
          metadata: { active: member.active }
        )

        render_success(serialize_member(member))
      end

      private

      def resolve_target_occupancy
        if current_user.primary_resident?
          current_occupancy
        else
          policy_scope(Occupancy).find(params.require(:occupancy_id))
        end
      end

      def family_member_params
        params.require(:family_member).permit(:full_name, :relationship, :date_of_birth, :phone, :email, :gender, :active, metadata: {})
      end

      def serialize_member(m)
        {
          id: m.id,
          property_id: m.property_id,
          occupancy_id: m.occupancy_id,
          unit_number: m.occupancy.unit.unit_number,
          full_name: m.full_name,
          relationship: m.relationship,
          date_of_birth: m.date_of_birth&.iso8601,
          phone: m.phone,
          email: m.email,
          gender: m.gender,
          active: m.active,
          metadata: m.metadata,
          created_at: m.created_at.iso8601
        }
      end
    end
  end
end
