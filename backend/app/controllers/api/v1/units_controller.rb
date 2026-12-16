module Api
  module V1
    class UnitsController < ApplicationController
      around_action :with_tenant_context

      def index
        units = policy_scope(Unit).includes(:building, active_occupancy: :primary_resident).order(:unit_number)
        units = units.where(building_id: params[:building_id]) if params[:building_id].present?
        units = units.where(occupancy_status: params[:occupancy_status]) if params[:occupancy_status].present?
        units = units.where(unit_type: params[:unit_type]) if params[:unit_type].present?
        render_success(units.map { |u| serialize_unit(u) })
      end

      def create
        unit = Unit.new(unit_params.merge(property: current_property))
        authorize unit
        unit.save!

        AuditLogger.log!(
          actor: current_user,
          property_id: current_property.id,
          action: "unit_created",
          resource_type: "Unit",
          resource_id: unit.id,
          request_id: request.request_id,
          ip_address: request.remote_ip,
          metadata: { unit_number: unit.unit_number, unit_type: unit.unit_type }
        )

        render_success(serialize_unit(unit), status: :created)
      end

      def update
        unit = policy_scope(Unit).find(params[:id])
        authorize unit
        # Unit occupancy_status is controlled by Occupancy domain services except maintenance/inactive/available when unoccupied
        attrs = unit_params
        if attrs[:occupancy_status].present? && unit.active_occupancy.present? && attrs[:occupancy_status] != "occupied"
          render_error(code: "unit_occupied", message: "Close or transfer the active occupancy before changing unit availability.", status: :unprocessable_entity)
          return
        end
        unit.update!(attrs)
        render_success(serialize_unit(unit))
      end

      private

      def unit_params
        params.require(:unit).permit(:building_id, :unit_number, :unit_type, :floor, :occupancy_status, :description, metadata: {})
      end

      def serialize_unit(u)
        {
          id: u.id,
          property_id: u.property_id,
          building_id: u.building_id,
          building_name: u.building&.name,
          unit_number: u.unit_number,
          unit_type: u.unit_type,
          floor: u.floor,
          occupancy_status: u.occupancy_status,
          description: u.description,
          metadata: u.metadata,
          active_occupancy_id: u.active_occupancy&.id,
          primary_resident_name: u.active_occupancy&.primary_resident&.full_name,
          created_at: u.created_at.iso8601
        }
      end
    end
  end
end
