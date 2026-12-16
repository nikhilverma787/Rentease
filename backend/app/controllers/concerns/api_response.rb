module ApiResponse
  extend ActiveSupport::Concern

  private

  def render_success(data = {}, status: :ok, meta: nil)
    payload = { data: data }
    payload[:meta] = meta if meta.present?
    payload[:request_id] = request.request_id
    render json: payload, status: status
  end

  def render_error(code:, message:, status: :unprocessable_entity, details: nil)
    error_body = {
      code: code,
      message: message,
      request_id: request.request_id
    }
    error_body[:details] = details if details.present?
    render json: { error: error_body }, status: status
  end
end
