module LineMessaging
  extend Dry::Monads::Result::Mixin

  BASE_URL = 'https://api.line.me/'.freeze #: ::String
  DATA_BASE_URL = 'https://api-data.line.me/'.freeze #: ::String
  TIMEOUT = 20 #: ::Integer
  OPEN_TIMEOUT = 5 #: ::Integer
  RETRIES = 3 #: ::Integer
  RATE_LIMIT = 2_000 #: ::Integer
  RATE_INTERVAL = 1.second #: untyped
  REQUEST_ID_HEADER = 'x-line-request-id'.freeze #: ::String
  RETRY_KEY_HEADER = 'X-Line-Retry-Key'.freeze #: ::String
  UUID_PATTERN = /\A[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\z/i #: ::Regexp

  # Transport retries are GET-only. Separately, dispatch can replay even a write
  # once after a 401 and a successful stateless token refresh. Return 429 immediately
  # so callers can distinguish rate limits from monthly quota exhaustion.
  RETRY_OPTIONS = {
    interval: 1.0,
    interval_randomness: 0.5,
    backoff_factor: 2,
    retry_statuses: [502, 503, 504],
    exceptions: [*Faraday::Retry::Middleware::DEFAULT_EXCEPTIONS, Faraday::ConnectionFailed],
    methods: %i[get]
  }.freeze #: ::Hash[::Symbol, untyped]

  # @rbs (?url: ::String, ?skip_auth: bool, ?timeout: ::Integer, ?open_timeout: ::Integer, ?retries: ::Integer, ?format: ::Symbol, ?adapter: untyped) -> ::Faraday::Connection
  def self.connection(
    url: config.base_url, skip_auth: false, timeout: config.timeout,
    open_timeout: config.open_timeout, retries: config.retries, format: :json, adapter: config.adapter
  )
    connection_pool.fetch(url:, skip_auth:, timeout:, open_timeout:, retries:, format:, adapter:)
  end

  # @rbs () -> void
  def self.reset_connections!
    connection_pool.reset!
  end

  # @rbs (::Symbol | ::String request_method, ::String path, ?untyped params, ?url: ::String, ?query: ::Hash[::Symbol, untyped]?, ?headers: ::Hash[::String, ::String]?, ?format: ::Symbol, ?retries: ::Integer, ?timeout: ::Integer, ?open_timeout: ::Integer) -> ::Dry::Monads::Result[untyped]
  def self.do_request(
    request_method, path, params = nil,
    url: config.base_url, query: nil, headers: nil, format: :json,
    retries: config.retries, timeout: config.timeout, open_timeout: config.open_timeout
  )
    dispatch(connection(url:, timeout:, open_timeout:, retries:, format:), request_method, path, params, query:, headers:)
  end

  # @rbs (::Symbol | ::String request_method, ::String path, ?untyped body, ?headers: ::Hash[::String, ::String]?, ?retries: ::Integer, ?timeout: ::Integer, ?open_timeout: ::Integer) -> ::Dry::Monads::Result[untyped]
  def self.do_data_request(request_method, path, body = nil, **)
    do_request(request_method, path, body, **, url: config.data_base_url, format: :raw)
  end

  # @rbs () -> ::String?
  def self.last_request_id
    Fiber[:line_messaging__request_id]
  end

  # @rbs () -> void
  def self.reset_request_id
    Fiber[:line_messaging__request_id] = nil
  end

  # @rbs () -> ::String
  def self.token_slot_key
    "line_messaging_#{channel_key}"
  end

  # @rbs () -> ::Symbol
  def self.rate_limit_key
    :"line_messaging_http_limit_#{channel_key}"
  end

  # @rbs (::StandardError error) -> bool
  def self.retryable_read?(error)
    return true if error.is_a?(Faraday::TimeoutError) || error.is_a?(Faraday::ConnectionFailed)

    error.is_a?(ApiError) && error.transient?
  end

  # @rbs (::StandardError error) -> bool
  def self.unapplied?(error)
    return true if error.is_a?(ThrottledError)

    error.is_a?(ApiError) && (error.retryable_non_delivery? || error.permanent_rejection?)
  end

  # @rbs (::StandardError error) -> bool
  def self.delivery_unknown?(error)
    return false if error.is_a?(ApiError) && error.duplicate_retry_key?

    (error.is_a?(ApiError) || error.is_a?(Faraday::Error)) && !unapplied?(error)
  end

  # @rbs () -> ::String
  def self.auth_token
    AccessTokens::Upsert.new.call!.value!.access_token
  end

  # @rbs (::Faraday::Response response) -> void
  def self.record_request_id(response)
    Fiber[:line_messaging__request_id] = response.headers[REQUEST_ID_HEADER]
  end

  # @rbs () -> ConnectionPool
  private_class_method def self.connection_pool
    @connection_pool ||= ConnectionPool.new
  end

  # @rbs (::Faraday::Connection conn, ::Symbol | ::String request_method, ::String path, untyped body, ?query: ::Hash[::Symbol, untyped]?, ?headers: ::Hash[::String, ::String]?) -> ::Dry::Monads::Result[untyped]
  private_class_method def self.dispatch(conn, request_method, path, body, query: nil, headers: nil)
    response = execute_request(conn, request_method, path, body, query:, headers:)

    if response.status == 401 && config.channel_access_token.blank? && AccessTokens::Upsert.new.call(force: true).success?
      response = execute_request(conn, request_method, path, body, query:, headers:)
    end

    record_request_id(response)

    response.success? ? Success(response) : Failure(ApiError.new(response))
  end

  # @rbs (::Faraday::Connection conn, ::Symbol | ::String request_method, ::String path, untyped body, query: ::Hash[::Symbol, untyped]?, headers: ::Hash[::String, ::String]?) -> ::Faraday::Response
  private_class_method def self.execute_request(conn, request_method, path, body, query:, headers:)
    reset_request_id

    conn.public_send(request_method, path, body) do |request|
      request.params.update(query) if query.present?
      request.headers.update(headers) if headers.present?
    end
  end

  # @rbs () -> ::String
  private_class_method def self.channel_key
    config.channel_id.presence || 'default'
  end
end
