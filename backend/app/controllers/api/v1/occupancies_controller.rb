module Api
  module V1
    class OccupanciesController < ApplicationController
      around_action :with_tenant_context, except: %i[transfer]

      def index
        scope = policy_scope(Occupancy).includes(:unit, :primary_resident, :family_members).order(move_in_date: :desc, id: :desc)
        scope = scope.where(unit_id: params[:unit_id]) if params[:unit_id].present?
        scope = scope.where(status: params[:status]) if params[:status].present?
        render_success(scope.map { |o| serialize_occupancy(o) })
      end

      def show
        occupancy = policy_scope(Occupancy).includes(:unit, :primary_resident, :family_members).find(params[:id])
        authorize occupancy
        render_success(serialize_occupancy(occupancy))
      end

      def create
        unit = policy_scope(Unit).find(params[:unit_id])
        authorize Occupancy.new(property: current_property, unit: unit)

        occ_params = params.require(:occupancy).permit(
          :move_in_date,
          resident: %i[email full_name phone password]
        )

        result = Occupancies::CreateService.call(
          actor: current_user,
          property: current_property,
          unit: unit,
          move_in_date: Date.parse(occ_params[:move_in_date].to_s),
          resident_params: occ_params[:resident].to_h.symbolize_keys,
          request_id: request.request_id,
          ip_address: request.remote_ip
        )

        payload = serialize_occupancy(result[:occupancy].reload)
        payload[:invitation_token] = result[:invitation_token] if result[:invitation_token].present? && !Rails.env.production?
        render_success(payload, status: :created)
      rescue Occupancies::CreateService::Error => e
        render_error(code: "occupancy_creation_failed", message: e.message, status: :unprocessable_entity)
      end

      def close
        occupancy = policy_scope(Occupancy).find(params[:id])
        authorize occupancy, :close?

        close_params = params.require(:occupancy).permit(:move_out_date, :reason, :next_unit_status, :deactivate_resident)
        closed = Occupancies::CloseService.call(
          actor: current_user,
          occupancy: occupancy,
          move_out_date: Date.parse(close_params[:move_out_date].to_s),
          reason: close_params[:reason],
          next_unit_status: close_params[:next_unit_status],
          deactivate_resident: ActiveModel::Type::Boolean.new.cast(close_params[:deactivate_resident]),
          request_id: request.request_id,
          ip_address: request.remote_ip
        )

        render_success(serialize_occupancy(closed))
      rescue Occupancies::CloseService::Error => e
        render_error(code: "occupancy_close_failed", message: e.message, status: :unprocessable_entity)
      end

      def transfer
        source_property = resolve_authorized_property
        return if performed?

        source_occupancy = nil
        TenantContext.with_property(source_property) do
          source_occupancy = policy_scope(Occupancy).find(params[:id])
          authorize source_occupancy, :transfer?
        end

        transfer_params = params.require(:transfer).permit(:destination_property_id, :destination_unit_id, :transfer_date, :reason)
        dest_property_id = transfer_params[:destination_property_id].presence || source_property.id
        dest_property = current_user.managed_properties.find_by(id: dest_property_id)
        unless dest_property
          render_error(code: "forbidden", message: "You do not have permission to manage the destination property.", status: :forbidden)
          return
        end

        dest_unit = nil
        TenantContext.with_property(dest_property) do
          dest_unit = Unit.find(transfer_params[:destination_unit_id])
        end

        new_occupancy = Occupancies::TransferService.call(
          actor: current_user,
          source_occupancy: source_occupancy,
          destination_unit: dest_unit,
          transfer_date: Date.parse(transfer_params[:transfer_date].to_s),
          reason: transfer_params[:reason],
          request_id: request.request_id,
          ip_address: request.remote_ip
        )

        payload = TenantContext.with_property(dest_property) do
          serialize_occupancy(new_occupancy.reload)
        end
        render_success(payload, status: :created)
      rescue Occupancies::TransferService::Error => e
        render_error(code: "occupancy_transfer_failed", message: e.message, status: :unprocessable_entity)
      end

      private

      def serialize_occupancy(o)
        {
          id: o.id,
          property_id: o.property_id,
          unit_id: o.unit_id,
          unit_number: o.unit.unit_number,
          unit_type: o.unit.unit_type,
          building_name: o.unit.building&.name,
          primary_resident: {
            id: o.primary_resident.id,
            full_name: o.primary_resident.full_name,
            email: o.primary_resident.email,
            phone: o.primary_resident.phone,
            status: o.primary_resident.status
          },
          status: o.status,
          move_in_date: o.move_in_date.iso8601,
          move_out_date: o.move_out_date&.iso8601,
          move_out_reason: o.move_out_reason,
          transferred_from_occupancy_id: o.transferred_from_occupancy_id,
          family_members_count: o.family_members.select(&:active).size,
          created_at: o.created_at.iso8601
        }
      end
    end
  end
end
