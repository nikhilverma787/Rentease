module Api
  module V1
    class AiAssistantController < ApplicationController
      def status
        used_today = AiUsageRecord.where(user_id: current_user.id).where("created_at >= ?", Time.current.beginning_of_day).count
        render_success(
          {
            enabled: Ai::AssistantService.enabled?,
            provider: Ai::AssistantService.enabled? ? Ai::AssistantService.provider : nil,
            model: Ai::AssistantService.enabled? ? Ai::AssistantService.configured_model : nil,
            daily_limit: Ai::AssistantService.daily_user_limit,
            used_today: used_today,
            max_input_chars: Ai::AssistantService.max_input_chars,
            privacy_notice: "RentEase AI Assistant only answers general questions, public FAQs, text summaries, and calculations. It never accesses resident, document, policy, billing, or payment records."
          }
        )
      end

      def faqs
        entries = CuratedKnowledgeEntry.published.order(:category, :title)
        render_success(entries.map { |e| { id: e.id, slug: e.slug, category: e.category, title: e.title, content: e.content } })
      end

      def chat
        message = params.require(:message)
        result = Ai::AssistantService.chat!(
          user: current_user,
          message: message
        )
        render_success(result)
      rescue Ai::AssistantService::DisabledError => e
        render_error(code: "ai_disabled", message: e.message, status: :service_unavailable)
      rescue Ai::AssistantService::RateLimitError => e
        render_error(code: "ai_rate_limited", message: e.message, status: :too_many_requests)
      rescue Ai::AssistantService::InputError => e
        render_error(code: "ai_invalid_input", message: e.message, status: :unprocessable_entity)
      rescue Ai::AssistantService::ConfigError => e
        render_error(code: "ai_unavailable", message: e.message, status: :bad_gateway)
      end
    end
  end
end
