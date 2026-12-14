module LineMessaging
  module Webhooks
    module Endpoint
      class Update
        include Operation

        # @rbs (endpoint: ::String) -> ::Dry::Monads::Result[::Hash[::Symbol, untyped]]
        def call(endpoint:)
          argument! endpoint: :required if endpoint.blank?
          argument! endpoint: :https_required unless endpoint.to_s.start_with?('https://')

          Success(request(:put, 'v2/bot/channel/webhook/endpoint', { endpoint: endpoint.to_s }))
        end
      end
    end
  end
end
