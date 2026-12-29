module LineMessaging
  class ApiError < Error
    RETRYABLE_NON_DELIVERY_STATUSES = [401].freeze #: ::Array[::Integer]
    PERMANENT_REJECTION_STATUSES = [400, 403, 404, 405, 410, 413, 415, 422].freeze #: ::Array[::Integer]
    UNREACHABLE_STATUSES = [403, 404].freeze #: ::Array[::Integer]
    QUOTA_LIMIT = /monthly limit/i #: ::Regexp

    attr_reader :raw_body, :response

    # @rbs (::Faraday::Response response) -> void
    def initialize(response)
      @response = response
      @raw_body = decode_body(response.body)

      super(error_message.to_s.presence || response.status.to_s)
      @fatal = permanent_rejection?
    end

    # @rbs () -> ::Integer
    def status
      @response.status
    end

    # @rbs () -> ::String?
    def request_id
      @response.headers&.[](REQUEST_ID_HEADER)
    end

    # @rbs () -> ::Array[::Hash[::Symbol, untyped]]
    def details
      return [] unless @raw_body.is_a?(Hash) && @raw_body[:details].is_a?(Array)

      @raw_body[:details].grep(Hash)
    end

    # @rbs () -> ::Integer?
    def retry_after
      Integer(@response.headers&.[]('retry-after'), exception: false)
    end

    # @rbs () -> bool
    def throttled?
      status == 429
    end

    # LINE returns 429 for both per-second rate limits and monthly message quota exhaustion.
    # @rbs () -> bool
    def quota_exceeded?
      throttled? && QUOTA_LIMIT.match?(message)
    end

    # @rbs () -> bool
    def rate_limited?
      throttled? && !quota_exceeded?
    end

    # On a keyed send, 409 means LINE already accepted that key. This check
    # sees only the status, not the endpoint or the original request headers.
    # @rbs () -> bool
    def duplicate_retry_key?
      status == 409
    end

    # For chat targets, 403/404 can indicate removal or blocking. These
    # statuses also cover unrelated permission errors and missing resources.
    # @rbs () -> bool
    def target_unreachable?
      UNREACHABLE_STATUSES.include?(status)
    end

    # @rbs () -> bool
    def retryable_non_delivery?
      rate_limited? || RETRYABLE_NON_DELIVERY_STATUSES.include?(status)
    end

    # @rbs () -> bool
    def permanent_rejection?
      quota_exceeded? || PERMANENT_REJECTION_STATUSES.include?(status)
    end

    # @rbs () -> bool
    def transient?
      retryable_non_delivery? || status == 408 || status >= 500
    end

    private

    # @rbs (untyped body) -> untyped
    def decode_body(body)
      return body unless body.is_a?(String) && body.present?

      Oj.load(body, symbol_keys: true, mode: :rails)
    rescue Oj::ParseError, EncodingError
      body
    end

    # @rbs () -> untyped
    def error_message
      return @raw_body unless @raw_body.is_a?(Hash)

      base = @raw_body[:message].presence || @raw_body[:error_description].presence || @raw_body[:error].presence
      formatted = detail_messages
      return base if formatted.empty?

      joined = formatted.join(', ')
      base ? "#{base} (#{joined})" : joined
    end

    # @rbs () -> ::Array[::String]
    def detail_messages
      details.filter_map do |detail|
        text = detail[:message].presence
        next unless text

        property = detail[:property].presence
        property ? "#{property}: #{text}" : text
      end
    end
  end
end
