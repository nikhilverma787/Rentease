module Api
  module V1
    class BuildingsController < ApplicationController
      around_action :with_tenant_context

      def index
        buildings = policy_scope(Building).order(:name)
        render_success(buildings.map { |b| serialize_building(b) })
      end

      def create
        building = Building.new(building_params.merge(property: current_property))
        authorize building
        building.save!

        AuditLogger.log!(
          actor: current_user,
          property_id: current_property.id,
          action: "building_created",
          resource_type: "Building",
          resource_id: building.id,
          request_id: request.request_id,
          ip_address: request.remote_ip
        )

        render_success(serialize_building(building), status: :created)
      end

      def update
        building = policy_scope(Building).find(params[:id])
        authorize building
        building.update!(building_params)
        render_success(serialize_building(building))
      end

      private

      def building_params
        params.require(:building).permit(:name, :code, :floors_count, :description, :status)
      end

      def serialize_building(b)
        {
          id: b.id,
          property_id: b.property_id,
          name: b.name,
          code: b.code,
          floors_count: b.floors_count,
          description: b.description,
          status: b.status,
          created_at: b.created_at.iso8601
        }
      end
    end
  end
end
