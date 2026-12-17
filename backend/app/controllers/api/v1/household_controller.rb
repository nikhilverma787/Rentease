module Api
  module V1
    class HouseholdController < ApplicationController
      around_action :with_tenant_context

      def show
        occupancy = resolve_household_occupancy
        return render_error(code: "not_found", message: "No occupancy found.", status: :not_found) unless occupancy

        authorize occupancy, :show?
        profile = ResidentProfile.find_or_create_by!(user: occupancy.primary_resident)

        render_success(
          {
            user: serialize_user(occupancy.primary_resident),
            profile: serialize_profile(profile),
            current_occupancy: serialize_occupancy(occupancy),
            occupancies: policy_scope(Occupancy).includes(:unit).order(move_in_date: :desc).map { |o| serialize_occupancy(o) },
            family_members: occupancy.family_members.order(:id).map { |fm| serialize_family_member(fm) }
          }
        )
      end

      def update_profile
        user_attrs = params.fetch(:user, {}).permit(:full_name, :phone)
        profile_attrs = params.fetch(:profile, {}).permit(
          :emergency_contact_name, :emergency_contact_phone, :occupation, :permanent_address, :notes
        )

        occupancy = if current_user.primary_resident?
          current_occupancy
        else
          policy_scope(Occupancy).find(params.require(:occupancy_id))
        end
        authorize occupancy, :update?
        target_user = occupancy.primary_resident

        profile = ResidentProfile.find_or_create_by!(user: target_user)

        ActiveRecord::Base.transaction do
          target_user.update!(user_attrs) if user_attrs.present?
          profile.update!(profile_attrs) if profile_attrs.present?
        end

        AuditLogger.log!(
          actor: current_user,
          property_id: current_property.id,
          action: "resident_profile_updated",
          resource_type: "User",
          resource_id: target_user.id,
          request_id: request.request_id,
          ip_address: request.remote_ip
        )

        render_success({ user: serialize_user(target_user), profile: serialize_profile(profile) })
      end

      private

      def resolve_household_occupancy
        if current_user.primary_resident?
          current_occupancy
        elsif params[:occupancy_id].present?
          policy_scope(Occupancy).find(params[:occupancy_id])
        else
          policy_scope(Occupancy).active.first || policy_scope(Occupancy).first
        end
      end

      def serialize_profile(p)
        {
          id: p.id,
          emergency_contact_name: p.emergency_contact_name,
          emergency_contact_phone: p.emergency_contact_phone,
          occupation: p.occupation,
          permanent_address: p.permanent_address,
          notes: p.notes
        }
      end

      def serialize_occupancy(o)
        {
          id: o.id,
          property_id: o.property_id,
          property_name: o.property.name,
          unit_id: o.unit_id,
          unit_number: o.unit.unit_number,
          unit_type: o.unit.unit_type,
          building_name: o.unit.building&.name,
          status: o.status,
          move_in_date: o.move_in_date.iso8601,
          move_out_date: o.move_out_date&.iso8601
        }
      end

      def serialize_family_member(fm)
        {
          id: fm.id,
          occupancy_id: fm.occupancy_id,
          full_name: fm.full_name,
          relationship: fm.relationship,
          date_of_birth: fm.date_of_birth&.iso8601,
          phone: fm.phone,
          email: fm.email,
          gender: fm.gender,
          active: fm.active
        }
      end
    end
  end
end
