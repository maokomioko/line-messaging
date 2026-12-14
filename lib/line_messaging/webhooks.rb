module LineMessaging
  module Webhooks
    HEADER = 'X-Line-Signature'.freeze #: ::String
    RACK_HEADER = 'HTTP_X_LINE_SIGNATURE'.freeze #: ::String

    # Computes the Base64 HMAC-SHA256 digest LINE sends in X-Line-Signature.
    # @rbs (body: ::String, secret: ::String) -> ::String
    def self.signature(body:, secret:)
      Base64.strict_encode64(OpenSSL::HMAC.digest('SHA256', secret, body))
    end
  end
end
