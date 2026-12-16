module Api
  module V1
    class PaymentMethodsController < ApplicationController
      around_action :with_tenant_context

      def index
        methods = policy_scope(PaymentMethod).order(:id)
        render_success(methods.map { |m| serialize_method(m) })
      end

      def create
        method_record = PaymentMethod.new(method_params.merge(property: current_property))
        authorize method_record

        if params.dig(:payment_method, :qr_code).present?
          qr = params[:payment_method][:qr_code]
          io = qr.respond_to?(:tempfile) ? qr.tempfile : qr
          io.rewind if io.respond_to?(:rewind)
          filename = qr.respond_to?(:original_filename) ? qr.original_filename : "qr.png"
          mime = Marcel::MimeType.for(io, name: filename)
          io.rewind if io.respond_to?(:rewind)
          method_record.qr_code.attach(io: io, filename: filename, content_type: mime)
        end

        method_record.save!

        AuditLogger.log!(
          actor: current_user,
          property_id: current_property.id,
          action: "payment_method_created",
          resource_type: "PaymentMethod",
          resource_id: method_record.id,
          request_id: request.request_id,
          ip_address: request.remote_ip
        )

        render_success(serialize_method(method_record), status: :created)
      end

      def update
        method_record = policy_scope(PaymentMethod).find(params[:id])
        authorize method_record

        if params.dig(:payment_method, :qr_code).present?
          qr = params[:payment_method][:qr_code]
          io = qr.respond_to?(:tempfile) ? qr.tempfile : qr
          io.rewind if io.respond_to?(:rewind)
          filename = qr.respond_to?(:original_filename) ? qr.original_filename : "qr.png"
          mime = Marcel::MimeType.for(io, name: filename)
          io.rewind if io.respond_to?(:rewind)
          method_record.qr_code.attach(io: io, filename: filename, content_type: mime)
        end

        method_record.update!(method_params)
        render_success(serialize_method(method_record))
      end

      def qr_code
        method_record = policy_scope(PaymentMethod).find(params[:id])
        authorize method_record, :qr_code?

        unless method_record.qr_code.attached?
          render_error(code: "not_found", message: "QR code not configured.", status: :not_found)
          return
        end

        send_data method_record.qr_code.download,
          filename: method_record.qr_code.filename.to_s,
          type: method_record.qr_code.content_type,
          disposition: "inline"
      end

      private

      def method_params
        params.require(:payment_method).permit(:method_type, :display_name, :upi_id, :phone_number, :account_name, :instructions, :active)
      end

      def serialize_method(m)
        {
          id: m.id,
          property_id: m.property_id,
          method_type: m.method_type,
          display_name: m.display_name,
          upi_id: m.upi_id,
          phone_number: m.phone_number,
          account_name: m.account_name,
          instructions: m.instructions,
          active: m.active,
          has_qr_code: m.qr_code.attached?,
          qr_code_path: m.qr_code.attached? ? "/api/v1/payment-methods/#{m.id}/qr-code" : nil,
          created_at: m.created_at.iso8601
        }
      end
    end
  end
end
