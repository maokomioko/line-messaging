module LineMessaging
  module Webhooks
    # Verifies the X-Line-Signature HMAC-SHA256 digest against the raw request body.
    class Verify
      include Operation

      # @rbs (headers: untyped, body: ::String) -> ::Dry::Monads::Result[bool]
      def call(headers:, body:)
        argument! headers: :required if headers.nil?
        argument! body: :required unless body.is_a?(String)

        secret = ::LineMessaging.config.channel_secret
        error! 'LINE channel secret is not configured' if secret.blank?

        received = extract_signature(headers)
        error! 'Missing LINE signature header' if received.blank?

        expected = Webhooks.signature(body:, secret:)
        error! 'LINE signature does not match' unless ActiveSupport::SecurityUtils.secure_compare(received.to_s, expected)

        Success(true)
      end

      private

      # @rbs (untyped headers) -> untyped
      def extract_signature(headers)
        direct = headers[HEADER] || headers['x-line-signature'.freeze] || headers[RACK_HEADER]
        return direct if direct.present? || !headers.respond_to?(:each)

        headers.find { |key, _| key.to_s.casecmp?(HEADER) || key.to_s.casecmp?(RACK_HEADER) }&.last
      end
    end
  end
end
