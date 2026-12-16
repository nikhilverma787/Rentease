module Api
  module V1
    module Admin
      class PropertiesController < BaseController
        def index
          properties = Property.includes(:admins).order(:name).map do |prop|
            serialize_property(prop)
          end
          render_success(properties)
        end

        def create
          property = Property.new(property_params.merge(created_by: current_user))
          property.save!

          AuditLogger.log!(
            actor: current_user,
            property_id: property.id,
            action: "property_created",
            resource_type: "Property",
            resource_id: property.id,
            request_id: request.request_id,
            ip_address: request.remote_ip,
            metadata: { name: property.name, code: property.code }
          )

          render_success(serialize_property(property), status: :created)
        end

        def update
          property = Property.find(params[:id])
          property.update!(property_params)

          AuditLogger.log!(
            actor: current_user,
            property_id: property.id,
            action: "property_updated",
            resource_type: "Property",
            resource_id: property.id,
            request_id: request.request_id,
            ip_address: request.remote_ip
          )

          render_success(serialize_property(property))
        end

        def assign_admin
          property = Property.find(params[:id])
          admin_user = User.find_by!(id: params.require(:user_id), role: "property_admin")

          assignment = PropertyAdmin.find_by(property: property, user: admin_user, active: true)
          unless assignment
            assignment = PropertyAdmin.create!(
              property: property,
              user: admin_user,
              assigned_by: current_user,
              active: true,
              assigned_at: Time.current
            )
          end

          AuditLogger.log!(
            actor: current_user,
            property_id: property.id,
            action: "property_admin_assigned",
            resource_type: "PropertyAdmin",
            resource_id: assignment.id,
            request_id: request.request_id,
            ip_address: request.remote_ip,
            metadata: { admin_user_id: admin_user.id }
          )

          render_success(serialize_property(property.reload), status: :created)
        end

        def remove_admin
          property = Property.find(params[:id])
          assignment = PropertyAdmin.find_by!(property: property, user_id: params[:user_id], active: true)
          assignment.update!(active: false, revoked_at: Time.current)

          AuditLogger.log!(
            actor: current_user,
            property_id: property.id,
            action: "property_admin_removed",
            resource_type: "PropertyAdmin",
            resource_id: assignment.id,
            request_id: request.request_id,
            ip_address: request.remote_ip,
            metadata: { admin_user_id: assignment.user_id }
          )

          render_success(serialize_property(property.reload))
        end

        private

        def property_params
          params.require(:property).permit(
            :name, :code, :property_type, :address_line_1, :address_line_2,
            :city, :state, :postal_code, :country, :status, settings: {}
          )
        end

        def serialize_property(prop)
          {
            id: prop.id,
            name: prop.name,
            code: prop.code,
            property_type: prop.property_type,
            address_line_1: prop.address_line_1,
            address_line_2: prop.address_line_2,
            city: prop.city,
            state: prop.state,
            postal_code: prop.postal_code,
            country: prop.country,
            status: prop.status,
            admins: prop.admins.map { |a| { id: a.id, full_name: a.full_name, email: a.email, status: a.status } },
            created_at: prop.created_at.iso8601
          }
        end
      end
    end
  end
end
