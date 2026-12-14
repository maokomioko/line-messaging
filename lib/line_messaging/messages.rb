module LineMessaging
  module Messages
    MAX_MESSAGES = 5 #: ::Integer
    MAX_MULTICAST_RECIPIENTS = 500 #: ::Integer
    VALIDATE_TYPES = %w[reply push multicast broadcast].freeze #: ::Array[::String]

    # @rbs (untyped messages) -> ::Array[::Hash[::Symbol | ::String, untyped]]
    def self.validate_messages!(messages)
      raise ArgumentError, 'messages: required' unless messages.is_a?(Array) && messages.any?
      raise ArgumentError, 'messages: max_5' if messages.size > MAX_MESSAGES
      raise ArgumentError, 'messages: invalid' unless messages.all? { |item| item.is_a?(Hash) && item.any? }

      messages
    end

    # @rbs (::String? retry_key) -> ::Hash[::String, ::String]?
    def self.retry_headers(retry_key)
      return if retry_key.nil?

      key = retry_key.to_s
      raise ArgumentError, 'retry_key: invalid_uuid' unless UUID_PATTERN.match?(key)

      { RETRY_KEY_HEADER => key }
    end

    private

    # @rbs (::String path, messages: ::Array[::Hash[::Symbol | ::String, untyped]], notification_disabled: bool, ?retry_key: ::String?, **untyped payload) -> ::Hash[::Symbol, untyped]
    def deliver(path, messages:, notification_disabled:, retry_key: nil, **payload)
      Messages.validate_messages!(messages)

      headers = Messages.retry_headers(retry_key)
      payload[:messages] = messages
      payload[:notificationDisabled] = notification_disabled

      request(:post, path, payload, headers:)
    end
  end
end
