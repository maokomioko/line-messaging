module LineMessaging
  module Operation
    def self.included(base)
      base.include Dry::Monads[:result]
      base.prepend(Call)
    end

    module Call
      def call(*, **, &)
        ::LineMessaging.reset_request_id

        super
      rescue StandardError => e
        Failure(e)
      end
    end

    def call!(...)
      result = call(...)
      raise result.failure if result.failure?

      result
    end

    private

    # @rbs (::Symbol request_method, ::String path, ?untyped params, ?url: ::String, ?query: ::Hash[::Symbol, untyped]?, ?headers: ::Hash[::String, ::String]?, ?retries: ::Integer, ?timeout: ::Integer, ?open_timeout: ::Integer) -> untyped
    def request(...)
      ::LineMessaging.do_request(...).value_or { |error| raise error }.body
    end

    # @rbs (::Symbol request_method, ::String path, ?untyped body, ?headers: ::Hash[::String, ::String]?, ?retries: ::Integer, ?timeout: ::Integer, ?open_timeout: ::Integer) -> ::Faraday::Response
    def data_request(...)
      ::LineMessaging.do_data_request(...).value_or { |error| raise error }
    end

    # @rbs (::String path) -> ::LineMessaging::binary_content
    def download(path)
      response = data_request(:get, path)

      {
        body: response.body,
        content_type: response.headers['content-type'],
        content_length: Integer(response.headers['content-length'], exception: false)
      }
    end

    # @rbs (untyped value) -> ::String
    def escape(value)
      URI.encode_uri_component(value.to_s)
    end

    # @rbs (::Symbol key, untyped values, max: ::Integer) -> ::Array[::String]
    def validate_ids!(key, values, max:)
      argument! key => :required unless values.is_a?(Array) && values.any?
      argument! key => :too_many if values.size > max
      argument! key => :invalid if values.any?(&:blank?)

      values.map(&:to_s)
    end

    # @rbs (**untyped attrs) -> bot
    def argument!(**attrs)
      key, reason = attrs.first
      raise ArgumentError, "#{key}: #{reason}"
    end

    # @rbs (::String message) -> bot
    def error!(message)
      raise Error.new(message, fatal: true)
    end
  end
end
