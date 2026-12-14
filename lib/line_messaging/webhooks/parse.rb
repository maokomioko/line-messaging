module LineMessaging
  module Webhooks
    # Verifies the raw webhook request and parses its JSON into symbol-keyed wire events.
    class Parse
      include Operation

      # @rbs (headers: untyped, body: ::String) -> ::Dry::Monads::Result[::LineMessaging::webhook_payload]
      def call(headers:, body:)
        Verify.new.call!(headers:, body:)

        payload = Oj.load(body, symbol_keys: true, mode: :rails)
        error! 'Invalid LINE webhook payload' unless payload.is_a?(Hash)

        Success(destination: payload[:destination], events: Array(payload[:events]))
      rescue Oj::ParseError, EncodingError
        error! 'Invalid LINE webhook JSON'
      end
    end
  end
end
