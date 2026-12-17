module Api
  module V1
    class PropertiesController < ApplicationController
      def index
        properties = policy_scope(Property).order(:name)
        render_success(properties.map { |p| serialize_property(p) })
      end

      def show
        property = Property.find(params[:id])
        authorize property
        render_success(serialize_property(property))
      end

      def create
        authorize Property
        property = Property.new(property_params.merge(created_by: current_user))
        property.save!
        render_success(serialize_property(property), status: :created)
      end

      def update
        property = Property.find(params[:id])
        authorize property
        property.update!(property_params)
        render_success(serialize_property(property))
      end

      private

      def property_params
        permitted = %i[
          name property_type address_line_1 address_line_2
          city state postal_code country
        ]
        permitted += %i[code status] if current_user.super_admin?
        params.require(:property).permit(*permitted, settings: {})
      end

      def serialize_property(p)
        {
          id: p.id,
          name: p.name,
          code: p.code,
          property_type: p.property_type,
          address_line_1: p.address_line_1,
          address_line_2: p.address_line_2,
          city: p.city,
          state: p.state,
          postal_code: p.postal_code,
          country: p.country,
          status: p.status,
          settings: p.settings,
          created_at: p.created_at.iso8601
        }
      end
    end
  end
end
