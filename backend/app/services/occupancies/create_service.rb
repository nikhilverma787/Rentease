module Occupancies
  class CreateService
    class Error < StandardError; end

    def self.call(**args)
      new(**args).call
    end

    def initialize(actor:, property:, unit:, move_in_date:, resident_params:, request_id: nil, ip_address: nil)
      @actor = actor
      @property = property
      @unit = unit
      @move_in_date = move_in_date
      @resident_params = resident_params
      @request_id = request_id
      @ip_address = ip_address
    end

    def call
      raise Error, "Unit does not belong to the active property." unless @unit.property_id == @property.id
      raise Error, "Unit is not available for occupancy." unless %w[available reserved].include?(@unit.occupancy_status)
      raise Error, "Unit already has an active occupancy." if Occupancy.active.exists?(unit_id: @unit.id)

      occupancy = nil
      resident = nil
      raw_invitation_token = nil

      TenantContext.with_property(@property) do
        @unit.lock!
        raise Error, "Unit is not available for occupancy." unless %w[available reserved].include?(@unit.occupancy_status)
        raise Error, "Unit already has an active occupancy." if Occupancy.active.exists?(unit_id: @unit.id)

        resident, raw_invitation_token = find_or_create_resident!
        ResidentProfile.find_or_create_by!(user: resident)

        occupancy = Occupancy.create!(
          property: @property,
          unit: @unit,
          primary_resident: resident,
          status: "active",
          move_in_date: @move_in_date,
          created_by: @actor
        )

        @unit.update!(occupancy_status: "occupied")

        Documents::GenerateRequestsService.call_for_occupancy!(occupancy: occupancy)

        AuditLogger.log!(
          actor: @actor,
          property_id: @property.id,
          action: "occupancy_created",
          resource_type: "Occupancy",
          resource_id: occupancy.id,
          request_id: @request_id,
          ip_address: @ip_address,
          metadata: { unit_id: @unit.id, unit_number: @unit.unit_number, primary_resident_id: resident.id }
        )
      end

      if raw_invitation_token.present?
        NotificationMailer.invitation_email(resident, raw_invitation_token, property: @property).deliver_later
        Notifications::DispatchService.notify!(
          user: resident,
          property: @property,
          event_type: "resident_invitation",
          title: "Invitation to #{@property.name}",
          body: "You have been assigned to unit #{@unit.unit_number}. Activate your account to complete onboarding.",
          idempotency_key: "resident_invitation:#{occupancy.id}"
        )
      end

      { occupancy: occupancy, invitation_token: raw_invitation_token }
    end

    private

    def find_or_create_resident!
      email = @resident_params[:email].to_s.strip.downcase
      existing = User.find_by("LOWER(email) = ?", email)

      if existing
        raise Error, "User exists with a non-resident role." unless existing.primary_resident?
        raise Error, "Resident account is suspended and cannot be assigned." if existing.status == "suspended"

        if existing.status == "deactivated"
          existing.update!(status: "active")
        end
        return [ existing, nil ]
      end

      password = @resident_params[:password].presence || SecureRandom.alphanumeric(20)
      activate_immediately = @resident_params[:password].present?

      user = User.create!(
        email: email,
        full_name: @resident_params[:full_name],
        phone: @resident_params[:phone],
        password: password,
        role: "primary_resident",
        status: activate_immediately ? "active" : "pending_activation"
      )

      raw_token = nil
      unless activate_immediately
        _, raw_token = Invitation.issue_for!(user: user, invited_by: @actor, property: @property)
      end

      [ user, raw_token ]
    end
  end
end
