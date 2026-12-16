module Occupancies
  class CloseService
    class Error < StandardError; end

    def self.call(**args)
      new(**args).call
    end

    def initialize(actor:, occupancy:, move_out_date:, reason: nil, next_unit_status: "available", deactivate_resident: false, request_id: nil, ip_address: nil)
      @actor = actor
      @occupancy = occupancy
      @move_out_date = move_out_date
      @reason = reason
      @next_unit_status = next_unit_status.presence || "available"
      @deactivate_resident = deactivate_resident
      @request_id = request_id
      @ip_address = ip_address
    end

    def call
      raise Error, "Only active or pending occupancies can be closed." unless %w[active pending].include?(@occupancy.status)
      raise Error, "Invalid next unit status." unless %w[available maintenance reserved inactive].include?(@next_unit_status)

      TenantContext.with_property(@occupancy.property) do
        @occupancy.update!(
          status: "closed",
          move_out_date: @move_out_date,
          move_out_reason: @reason,
          closed_by: @actor
        )

        @occupancy.unit.update!(occupancy_status: @next_unit_status)

        if @deactivate_resident
          has_other_active = Occupancy.where(primary_resident_id: @occupancy.primary_resident_id, status: "active").exists?
          @occupancy.primary_resident.update!(status: "deactivated") unless has_other_active
        end

        AuditLogger.log!(
          actor: @actor,
          property_id: @occupancy.property_id,
          action: "occupancy_closed",
          resource_type: "Occupancy",
          resource_id: @occupancy.id,
          request_id: @request_id,
          ip_address: @ip_address,
          metadata: {
            unit_id: @occupancy.unit_id,
            move_out_date: @move_out_date.to_s,
            reason: @reason,
            next_unit_status: @next_unit_status
          }
        )
      end

      Notifications::DispatchService.notify!(
        user: @occupancy.primary_resident,
        property: @occupancy.property,
        event_type: "occupancy_closure",
        title: "Occupancy Closed — #{@occupancy.unit.unit_number}",
        body: "Your occupancy for unit #{@occupancy.unit.unit_number} has been closed as of #{@move_out_date}.",
        idempotency_key: "occupancy_closure:#{@occupancy.id}"
      )

      @occupancy
    end
  end
end
