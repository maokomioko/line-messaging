module LineMessaging
  module Webhooks
    module Endpoint
      class Test
        include Operation

        # @rbs (?endpoint: ::String?) -> ::Dry::Monads::Result[::Hash[::Symbol, untyped]]
        def call(endpoint: nil)
          argument! endpoint: :https_required if endpoint.present? && !endpoint.to_s.start_with?('https://')

          Success(request(:post, 'v2/bot/channel/webhook/test', endpoint.present? ? { endpoint: endpoint.to_s } : {}))
        end
      end
    end
  end
end
