module Api
  module V1
    class DocumentRequestsController < ApplicationController
      around_action :with_tenant_context

      def index
        requests = policy_scope(DocumentRequest)
          .includes(:document_requirement, :target_user, :target_family_member, occupancy: [ :unit, :primary_resident ], document_submissions: :document_reviews)
          .order(created_at: :desc)
        requests = requests.where(status: params[:status]) if params[:status].present?
        requests = requests.where(occupancy_id: params[:occupancy_id]) if params[:occupancy_id].present?

        render_success(requests.map { |r| serialize_request(r) })
      end

      def show
        doc_request = policy_scope(DocumentRequest)
          .includes(:document_requirement, :target_user, :target_family_member, occupancy: [ :unit, :primary_resident ], document_submissions: :document_reviews)
          .find(params[:id])
        authorize doc_request
        render_success(serialize_request(doc_request))
      end

      def submit
        doc_request = policy_scope(DocumentRequest).find(params[:id])
        authorize doc_request, :submit?

        submission = Documents::SubmitDocumentService.call(
          actor: current_user,
          document_request: doc_request,
          file: params[:file],
          notes: params[:notes],
          request_id: request.request_id,
          ip_address: request.remote_ip
        )

        render_success(serialize_submission(submission), status: :created)
      rescue Documents::SubmitDocumentService::Error => e
        render_error(code: "document_upload_failed", message: e.message, status: :unprocessable_entity)
      end

      def waive
        doc_request = policy_scope(DocumentRequest).find(params[:id])
        authorize doc_request, :waive?
        doc_request.update!(status: "waived", waived_reason: params.require(:reason))

        AuditLogger.log!(
          actor: current_user,
          property_id: current_property.id,
          action: "document_request_waived",
          resource_type: "DocumentRequest",
          resource_id: doc_request.id,
          request_id: request.request_id,
          ip_address: request.remote_ip,
          metadata: { reason: doc_request.waived_reason }
        )

        render_success(serialize_request(doc_request))
      end

      private

      def serialize_request(r)
        {
          id: r.id,
          property_id: r.property_id,
          occupancy_id: r.occupancy_id,
          unit_number: r.occupancy.unit.unit_number,
          primary_resident_name: r.occupancy.primary_resident.full_name,
          requirement: {
            id: r.document_requirement.id,
            name: r.document_requirement.name,
            description: r.document_requirement.description,
            target_type: r.document_requirement.target_type,
            required: r.document_requirement.required,
            review_required: r.document_requirement.review_required,
            allowed_formats: r.document_requirement.allowed_formats,
            max_file_size_bytes: r.document_requirement.max_file_size_bytes
          },
          target_type: r.target_type,
          target_name: r.target_family_member&.full_name || r.target_user&.full_name || "Household",
          status: r.status,
          due_date: r.due_date&.iso8601,
          expires_at: r.expires_at&.iso8601,
          waived_reason: r.waived_reason,
          submissions: r.document_submissions.map { |s| serialize_submission(s) },
          created_at: r.created_at.iso8601
        }
      end

      def serialize_submission(s)
        {
          id: s.id,
          document_request_id: s.document_request_id,
          version_number: s.version_number,
          status: s.status,
          original_filename: s.original_filename,
          content_type: s.content_type,
          byte_size: s.byte_size,
          notes: s.notes,
          submitted_at: s.submitted_at.iso8601,
          download_path: "/api/v1/document-submissions/#{s.id}/download?property_id=#{s.property_id}",
          reviews: s.document_reviews.map do |rev|
            {
              id: rev.id,
              decision: rev.decision,
              reason: rev.reason,
              reviewer_id: rev.reviewer_id,
              reviewed_at: rev.reviewed_at.iso8601
            }
          end
        }
      end
    end
  end
end
