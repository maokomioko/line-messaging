module LineMessaging
  class AuthenticationMiddleware < Faraday::Middleware
    # @rbs (untyped env) -> void
    def on_request(env)
      env.request_headers['Authorization'] = "Bearer #{::LineMessaging.auth_token}"
    end
  end

  class RateLimiterMiddleware < Faraday::Middleware
    # @rbs (untyped env) -> void
    def on_request(_env)
      config = ::LineMessaging.config
      return if config.rate_limit.nil?

      config.rate_limiter.throttle!(
        key: ::LineMessaging.rate_limit_key,
        threshold: config.rate_limit,
        interval: config.rate_interval
      )
    end
  end

  # Builds and caches Faraday connections keyed by endpoint/transport options so persistent adapters reuse pools.
  class ConnectionPool
    MAX_ENTRIES = 32 #: ::Integer

    def initialize
      @connections = {}
      @mutex = Mutex.new
    end

    # @rbs (url: ::String, skip_auth: bool, timeout: ::Integer, open_timeout: ::Integer, retries: ::Integer, format: ::Symbol, adapter: untyped) -> ::Faraday::Connection
    def fetch(url:, skip_auth:, timeout:, open_timeout:, retries:, format:, adapter:)
      key = [url, skip_auth, timeout, open_timeout, retries, format, adapter]

      @mutex.synchronize do
        @connections[key] ||= begin
          @connections.shift if @connections.size >= MAX_ENTRIES
          build(url:, skip_auth:, timeout:, open_timeout:, retries:, format:, adapter:)
        end
      end
    end

    # @rbs (url: ::String, skip_auth: bool, timeout: ::Integer, open_timeout: ::Integer, retries: ::Integer, format: ::Symbol, adapter: untyped) -> ::Faraday::Connection
    def build(url:, skip_auth:, timeout:, open_timeout:, retries:, format:, adapter:)
      Faraday.new(url:) do |builder|
        builder.use AuthenticationMiddleware unless skip_auth
        unless format == :raw
          builder.request(format == :form ? :url_encoded : :json)
          builder.response :json, parser_options: { symbolize_names: true, mode: :rails, decoder: [Oj, :load] }
        end
        builder.request :retry, RETRY_OPTIONS.merge(max: retries) if retries.positive?
        builder.use RateLimiterMiddleware unless skip_auth
        builder.options[:timeout] = timeout
        builder.options[:open_timeout] = open_timeout
        builder.adapter(*adapter) if adapter
      end
    end

    # @rbs () -> void
    def reset!
      @mutex.synchronize { @connections.clear }
    end
  end
end
