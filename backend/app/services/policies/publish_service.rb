module Policies
  class PublishService
    def self.call(**args)
      new(**args).call
    end

    def initialize(actor:, policy:, title: nil, body: nil, effective_date: nil, request_id: nil, ip_address: nil)
      @actor = actor
      @policy = policy
      @title = title
      @body = body
      @effective_date = effective_date
      @request_id = request_id
      @ip_address = ip_address
    end

    def call
      property = @policy.property
      version = nil

      TenantContext.with_property(property) do
        @policy.lock!
        latest = @policy.policy_versions.first

        if @policy.status == "draft" && latest.present? && latest.published_at.nil?
          version = latest
          version.update!(
            title: @title.presence || version.title,
            body: @body.presence || version.body,
            effective_date: @effective_date || version.effective_date,
            published_at: Time.current,
            published_by: @actor
          )
        else
          next_num = (latest&.version_number || 0) + 1
          version = PolicyVersion.create!(
            property: property,
            policy: @policy,
            version_number: next_num,
            title: @title.presence || @policy.title,
            body: @body.presence || latest&.body.to_s,
            effective_date: @effective_date || Date.current,
            published_at: Time.current,
            published_by: @actor
          )
        end

        @policy.update!(
          title: version.title,
          status: "published",
          current_version: version
        )

        AuditLogger.log!(
          actor: @actor,
          property_id: property.id,
          action: "policy_published",
          resource_type: "Policy",
          resource_id: @policy.id,
          request_id: @request_id,
          ip_address: @ip_address,
          metadata: { version_number: version.version_number, effective_date: version.effective_date.to_s }
        )
      end

      Occupancy.active.includes(:primary_resident).where(property_id: property.id).find_each do |occ|
        Notifications::DispatchService.notify!(
          user: occ.primary_resident,
          property: property,
          event_type: "new_policy_published",
          title: "Policy Published: #{@policy.title}",
          body: "Version #{version.version_number} of '#{@policy.title}' is effective #{version.effective_date}.",
          idempotency_key: "policy_published:#{version.id}:user:#{occ.primary_resident_id}"
        )
      end

      @policy.reload
    end
  end
end
