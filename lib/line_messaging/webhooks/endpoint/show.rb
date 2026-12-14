module LineMessaging
  module Webhooks
    module Endpoint
      class Show
        include Operation

        # @rbs () -> ::Dry::Monads::Result[::Hash[::Symbol, untyped]]
        def call
          Success(request(:get, 'v2/bot/channel/webhook/endpoint'))
        end
      end
    end
  end
end
