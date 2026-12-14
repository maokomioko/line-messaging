module LineMessaging
  module AccessTokens
    module Stateless
      # Issues a stateless channel access token (valid for 15 minutes, unlimited concurrent tokens).
      class Create
        include Operation

        # @rbs (?channel_id: ::String?, ?channel_secret: ::String?) -> ::Dry::Monads::Result[::Hash[::Symbol, untyped]]
        def call(channel_id: ::LineMessaging.config.channel_id, channel_secret: ::LineMessaging.config.channel_secret)
          argument! channel_id: :required if channel_id.blank?
          argument! channel_secret: :required if channel_secret.blank?

          response = ::LineMessaging.connection(skip_auth: true, retries: 0, format: :form).post(
            'oauth2/v3/token',
            { grant_type: 'client_credentials', client_id: channel_id.to_s, client_secret: channel_secret.to_s }
          )

          ::LineMessaging.record_request_id(response)

          raise ApiError, response unless response.success? && response.body.is_a?(Hash) && response.body[:access_token].present?

          Success(response.body)
        end
      end
    end
  end
end
