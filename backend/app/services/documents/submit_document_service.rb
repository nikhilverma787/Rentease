module Documents
  class SubmitDocumentService
    class Error < StandardError; end

    def self.call(**args)
      new(**args).call
    end

    def initialize(actor:, document_request:, file:, notes: nil, request_id: nil, ip_address: nil)
      @actor = actor
      @document_request = document_request
      @file = file
      @notes = notes
      @request_id = request_id
      @ip_address = ip_address
    end

    def call
      raise Error, "No file uploaded." if @file.blank?
      raise Error, "Document request is waived and does not accept uploads." if @document_request.status == "waived"

      requirement = @document_request.document_requirement
      property = @document_request.property

      io = @file.respond_to?(:tempfile) ? @file.tempfile : @file
      io.rewind if io.respond_to?(:rewind)
      detected_mime = Marcel::MimeType.for(io, name: original_filename)
      io.rewind if io.respond_to?(:rewind)

      allowed_mimes = DocumentSubmission.allowed_mimes_for(requirement.allowed_formats)
      unless allowed_mimes.include?(detected_mime)
        raise Error, "File signature (#{detected_mime}) is not allowed. Allowed formats: #{requirement.allowed_formats.join(', ')}."
      end

      byte_size = @file.respond_to?(:size) ? @file.size : io.size
      if byte_size > requirement.max_file_size_bytes
        raise Error, "File size exceeds limit of #{requirement.max_file_size_bytes} bytes."
      end

      submission = nil

      TenantContext.with_property(property) do
        @document_request.lock!
        next_version = (@document_request.document_submissions.maximum(:version_number) || 0) + 1
        auto_approve = !requirement.review_required?

        submission = DocumentSubmission.new(
          property: property,
          document_request: @document_request,
          uploaded_by: @actor,
          version_number: next_version,
          status: auto_approve ? "approved" : "submitted",
          original_filename: original_filename,
          content_type: detected_mime,
          byte_size: byte_size,
          notes: @notes,
          submitted_at: Time.current
        )
        submission.file.attach(
          io: io,
          filename: original_filename,
          content_type: detected_mime
        )
        submission.save!

        new_req_status = auto_approve ? "approved" : "submitted"
        expires_at = if auto_approve && requirement.renewal_interval_days.present?
          Date.current + requirement.renewal_interval_days.days
        end

        @document_request.update!(
          status: new_req_status,
          expires_at: expires_at || @document_request.expires_at
        )

        AuditLogger.log!(
          actor: @actor,
          property_id: property.id,
          action: "document_submitted",
          resource_type: "DocumentSubmission",
          resource_id: submission.id,
          request_id: @request_id,
          ip_address: @ip_address,
          metadata: {
            document_request_id: @document_request.id,
            version_number: next_version,
            content_type: detected_mime,
            byte_size: byte_size
          }
        )
      end

      submission
    end

    private

    def original_filename
      if @file.respond_to?(:original_filename)
        @file.original_filename.to_s
      elsif @file.respond_to?(:path)
        File.basename(@file.path)
      else
        "document"
      end
    end
  end
end
