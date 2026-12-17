module Api
  module V1
    class DocumentSubmissionsController < ApplicationController
      around_action :with_tenant_context

      def show
        submission = policy_scope(DocumentSubmission).includes(:document_reviews).find(params[:id])
        authorize submission
        render_success(serialize_submission(submission))
      end

      def download
        submission = policy_scope(DocumentSubmission).find(params[:id])
        authorize submission, :download?

        unless submission.file.attached?
          render_error(code: "file_missing", message: "File attachment not found.", status: :not_found)
          return
        end

        AuditLogger.log!(
          actor: current_user,
          property_id: current_property.id,
          action: "document_downloaded",
          resource_type: "DocumentSubmission",
          resource_id: submission.id,
          request_id: request.request_id,
          ip_address: request.remote_ip,
          metadata: { version_number: submission.version_number }
        )

        # Serve privately through authorized Rails stream (never expose raw public R2 URL)
        send_data submission.file.download,
          filename: submission.original_filename,
          type: submission.content_type,
          disposition: "inline"
      end

      def approve
        review_with("approved")
      end

      def reject
        review_with("rejected")
      end

      def request_resubmission
        review_with("resubmission_required")
      end

      private

      def review_with(decision)
        submission = policy_scope(DocumentSubmission).find(params[:id])
        authorize submission, :review?

        review = Documents::ReviewDocumentService.call(
          actor: current_user,
          submission: submission,
          decision: decision,
          reason: params[:reason],
          request_id: request.request_id,
          ip_address: request.remote_ip
        )

        render_success(
          {
            submission_id: submission.id,
            status: submission.reload.status,
            review: {
              id: review.id,
              decision: review.decision,
              reason: review.reason,
              reviewed_at: review.reviewed_at.iso8601
            }
          }
        )
      rescue Documents::ReviewDocumentService::Error => e
        render_error(code: "document_review_failed", message: e.message, status: :unprocessable_entity)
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
              reviewed_at: rev.reviewed_at.iso8601
            }
          end
        }
      end
    end
  end
end
