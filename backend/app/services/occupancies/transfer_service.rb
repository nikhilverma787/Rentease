module Occupancies
  class TransferService
    class Error < StandardError; end

    def self.call(**args)
      new(**args).call
    end

    def initialize(actor:, source_occupancy:, destination_unit:, transfer_date:, reason: nil, request_id: nil, ip_address: nil)
      @actor = actor
      @source_occupancy = source_occupancy
      @destination_unit = destination_unit
      @transfer_date = transfer_date
      @reason = reason
      @request_id = request_id
      @ip_address = ip_address
    end

    def call
      raise Error, "Source occupancy must be active." unless @source_occupancy.status == "active"
      raise Error, "Destination unit cannot be the same as source unit." if @source_occupancy.unit_id == @destination_unit.id
      raise Error, "Destination unit is not available." unless %w[available reserved].include?(@destination_unit.occupancy_status)

      source_property = @source_occupancy.property
      dest_property = @destination_unit.property

      unless @actor.property_admins.active.exists?(property_id: dest_property.id)
        raise Error, "You do not have permission to manage the destination property."
      end

      new_occupancy = nil

      ActiveRecord::Base.transaction do
        active_members_snapshot = nil

        TenantContext.with_property(source_property) do
          @source_occupancy.lock!
          raise Error, "Source occupancy must be active." unless @source_occupancy.status == "active"
          raise Error, "Destination unit already has an active occupancy." if source_property.id == dest_property.id && Occupancy.active.exists?(unit_id: @destination_unit.id)

          active_members_snapshot = @source_occupancy.family_members.active.map do |fm|
            {
              full_name: fm.full_name,
              relationship: fm.relationship,
              date_of_birth: fm.date_of_birth,
              phone: fm.phone,
              email: fm.email,
              gender: fm.gender,
              metadata: fm.metadata
            }
          end

          @source_occupancy.update!(
            status: "closed",
            move_out_date: @transfer_date,
            move_out_reason: @reason.presence || "Transferred to unit #{@destination_unit.unit_number}",
            closed_by: @actor
          )

          @source_occupancy.unit.update!(occupancy_status: "available")
        end

        TenantContext.with_property(dest_property) do
          @destination_unit.lock!
          raise Error, "Destination unit is not available." unless %w[available reserved].include?(@destination_unit.occupancy_status)
          raise Error, "Destination unit already has an active occupancy." if Occupancy.active.exists?(unit_id: @destination_unit.id)

          new_occupancy = Occupancy.create!(
            property: dest_property,
            unit: @destination_unit,
            primary_resident: @source_occupancy.primary_resident,
            status: "active",
            move_in_date: @transfer_date,
            transferred_from_occupancy: @source_occupancy,
            created_by: @actor
          )

          @destination_unit.update!(occupancy_status: "occupied")

          active_members_snapshot.each do |attrs|
            FamilyMember.create!(
              attrs.merge(
                property: dest_property,
                occupancy: new_occupancy,
                primary_resident: @source_occupancy.primary_resident,
                active: true
              )
            )
          end

          Documents::GenerateRequestsService.call_for_occupancy!(occupancy: new_occupancy)

          AuditLogger.log!(
            actor: @actor,
            property_id: dest_property.id,
            action: "occupancy_transferred",
            resource_type: "Occupancy",
            resource_id: new_occupancy.id,
            request_id: @request_id,
            ip_address: @ip_address,
            metadata: {
              from_occupancy_id: @source_occupancy.id,
              from_unit_id: @source_occupancy.unit_id,
              to_unit_id: @destination_unit.id,
              transfer_date: @transfer_date.to_s
            }
          )
        end
      end

      Notifications::DispatchService.notify!(
        user: new_occupancy.primary_resident,
        property: dest_property,
        event_type: "occupancy_transfer",
        title: "Unit Transfer Completed",
        body: "Your household has been transferred to unit #{@destination_unit.unit_number} at #{dest_property.name}.",
        idempotency_key: "occupancy_transfer:#{new_occupancy.id}"
      )

      new_occupancy
    end
  end
end
