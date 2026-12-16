module Documents
  class CreateRequirementService
    def self.call(**args)
      new(**args).call
    end

    def initialize(actor:, property:, params:, request_id: nil, ip_address: nil)
      @actor = actor
      @property = property
      @params = params
      @request_id = request_id
      @ip_address = ip_address
    end

    def call
      requirement = nil
      created_requests = []

      TenantContext.with_property(@property) do
        requirement = DocumentRequirement.create!(@params.merge(property: @property, created_by: @actor))
        created_requests = Documents::GenerateRequestsService.call_for_requirement!(requirement: requirement)

        AuditLogger.log!(
          actor: @actor,
          property_id: @property.id,
          action: "document_requirement_created",
          resource_type: "DocumentRequirement",
          resource_id: requirement.id,
          request_id: @request_id,
          ip_address: @ip_address,
          metadata: { name: requirement.name, target_type: requirement.target_type, generated_requests: created_requests.size }
        )
      end

      notified_user_ids = Set.new
      created_requests.each do |doc_req|
        resident = doc_req.occupancy.primary_resident
        next if notified_user_ids.include?(resident.id)

        notified_user_ids.add(resident.id)
        Notifications::DispatchService.notify!(
          user: resident,
          property: @property,
          event_type: "new_document_requirement",
          title: "New Document Requirement: #{requirement.name}",
          body: "Please submit '#{requirement.name}'#{requirement.deadline ? " by #{requirement.deadline}" : ''}.",
          idempotency_key: "new_doc_req:#{requirement.id}:user:#{resident.id}"
        )
      end

      requirement
    end
  end
end
