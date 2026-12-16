module Ai
  module AssistantService
    class DisabledError < StandardError; end
    class ConfigError < StandardError; end
    class RateLimitError < StandardError; end
    class InputError < StandardError; end

    PROVIDER_ALLOWLIST = {
      "groq" => %w[
        llama-3.3-70b-versatile
        llama-3.1-8b-instant
        mixtral-8x7b-32768
      ].freeze,
      "gemini" => %w[
        gemini-2.0-flash
        gemini-2.0-flash-lite
        gemini-2.5-flash
      ].freeze
    }.freeze

    SYSTEM_PROMPT = <<~PROMPT.freeze
      You are RentEase Helper, an optional general-purpose assistant for RentEase.
      You ONLY explain general property-management terminology, answer curated public RentEase FAQs,
      summarize text explicitly provided by the user, draft general polite messages, or do basic arithmetic.
      You DO NOT have access to any resident records, family members, private documents, property policies,
      bills, payments, or databases. If asked for private account or property data, politely explain that
      you cannot access private business records and direct the user to the appropriate RentEase screen.
    PROMPT

    module_function

    def enabled?
      ActiveModel::Type::Boolean.new.cast(ENV.fetch("AI_ENABLED", "false"))
    end

    def provider
      ENV.fetch("AI_PROVIDER", "groq").to_s.strip.downcase
    end

    def configured_model
      case provider
      when "groq"
        ENV.fetch("GROQ_MODEL", "llama-3.3-70b-versatile")
      when "gemini"
        ENV.fetch("GEMINI_MODEL", "gemini-2.0-flash")
      end
    end

    def max_input_chars
      ENV.fetch("AI_MAX_INPUT_CHARS", 8000).to_i
    end

    def max_output_tokens
      ENV.fetch("AI_MAX_OUTPUT_TOKENS", 1200).to_i
    end

    def request_timeout_seconds
      ENV.fetch("AI_REQUEST_TIMEOUT_SECONDS", 30).to_i
    end

    def daily_user_limit
      ENV.fetch("AI_DAILY_USER_LIMIT", 30).to_i
    end

    def chat!(user:, message:, property_id: nil)
      raise DisabledError, "AI assistant is disabled." unless enabled?

      prov = provider
      model = configured_model.to_s.strip
      allowed_models = PROVIDER_ALLOWLIST[prov]
      raise ConfigError, "Unsupported AI provider '#{prov}'." if allowed_models.nil?
      raise ConfigError, "Model '#{model}' is not in the #{prov} allowlist." unless allowed_models.include?(model)

      text = message.to_s.strip
      raise InputError, "Message cannot be blank." if text.blank?
      raise InputError, "Message exceeds maximum length of #{max_input_chars} characters." if text.length > max_input_chars

      used_today = AiUsageRecord.where(user_id: user.id).where("created_at >= ?", Time.current.beginning_of_day).count
      raise RateLimitError, "Daily AI assistant limit (#{daily_user_limit}) reached." if used_today >= daily_user_limit

      api_key = prov == "groq" ? ENV["GROQ_API_KEY"] : ENV["GEMINI_API_KEY"]
      raise ConfigError, "API key for #{prov} is not configured." if api_key.blank?

      started_at = Process.clock_gettime(Process::CLOCK_MONOTONIC)
      status = "success"
      reply_text = nil
      output_tokens = 0

      begin
        ctx = build_isolated_context(prov, api_key)
        llm_provider = prov == "groq" ? :openai : :gemini
        chat = ctx.chat(model: model, provider: llm_provider, assume_model_exists: true)
        chat.with_instructions(SYSTEM_PROMPT)
        chat.with_tools(Ai::Tools::CalculatorTool, Ai::Tools::PublicFaqTool)
        chat.with_params(max_tokens: max_output_tokens)

        response = chat.ask(text)
        reply_text = response.content.to_s
        output_tokens = response.output_tokens.to_i
      rescue StandardError => e
        status = "error"
        Rails.logger.warn("[RentEase AI] Provider #{prov} error: #{e.class}: #{e.message}")
        raise ConfigError, "AI provider request failed. Core RentEase operations are unaffected."
      ensure
        duration_ms = ((Process.clock_gettime(Process::CLOCK_MONOTONIC) - started_at) * 1000).round
        AiUsageRecord.create!(
          user: user,
          property_id: property_id,
          provider: prov,
          model: model,
          input_chars: text.length,
          output_tokens: output_tokens,
          status: status,
          duration_ms: duration_ms,
          created_at: Time.current
        )
      end

      {
        reply: reply_text,
        provider: prov,
        model: model,
        privacy_notice: "This assistant has no access to your private documents, bills, payments, or resident records."
      }
    end

    def build_isolated_context(prov, api_key)
      RubyLLM.context do |config|
        config.request_timeout = request_timeout_seconds
        config.max_retries = 0
        if prov == "groq"
          config.openai_api_key = api_key
          config.openai_api_base = "https://api.groq.com/openai/v1"
        else
          config.gemini_api_key = api_key
        end
      end
    end
    private_class_method :build_isolated_context
  end
end
