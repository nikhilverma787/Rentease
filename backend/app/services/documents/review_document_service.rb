module Documents
  class ReviewDocumentService
    class Error < StandardError; end

    def self.call(**args)
      new(**args).call
    end

    def initialize(actor:, submission:, decision:, reason: nil, request_id: nil, ip_address: nil)
      @actor = actor
      @submission = submission
      @decision = decision.to_s
      @reason = reason
      @request_id = request_id
      @ip_address = ip_address
    end

    def call
      raise Error, "Invalid review decision." unless DocumentReview::DECISIONS.include?(@decision)
      if %w[rejected resubmission_required].include?(@decision) && @reason.blank?
        raise Error, "A reason is required when rejecting or requesting resubmission."
      end

      doc_request = @submission.document_request
      property = @submission.property
      requirement = doc_request.document_requirement
      review = nil

      TenantContext.with_property(property) do
        @submission.lock!
        doc_request.lock!

        review = DocumentReview.create!(
          property: property,
          document_submission: @submission,
          reviewer: @actor,
          decision: @decision,
          reason: @reason,
          reviewed_at: Time.current
        )

        @submission.update!(status: @decision)

        expires_at = if @decision == "approved" && requirement.renewal_interval_days.present?
          Date.current + requirement.renewal_interval_days.days
        end

        doc_request.update!(
          status: @decision,
          expires_at: expires_at || doc_request.expires_at
        )

        AuditLogger.log!(
          actor: @actor,
          property_id: property.id,
          action: "document_reviewed",
          resource_type: "DocumentSubmission",
          resource_id: @submission.id,
          request_id: @request_id,
          ip_address: @ip_address,
          metadata: {
            document_request_id: doc_request.id,
            decision: @decision,
            version_number: @submission.version_number
          }
        )
      end

      event_type = case @decision
      when "approved" then "document_approved"
      when "rejected" then "document_rejected"
      else "resubmission_requested"
      end

      Notifications::DispatchService.notify!(
        user: doc_request.occupancy.primary_resident,
        property: property,
        event_type: event_type,
        title: "Document #{ @decision.tr('_', ' ').titleize }: #{requirement.name}",
        body: @decision == "approved" ? "Your submission for #{requirement.name} was approved." : "Your submission for #{requirement.name} requires attention: #{@reason}",
        idempotency_key: "doc_review:#{review.id}"
      )

      review
    end
  end
end
