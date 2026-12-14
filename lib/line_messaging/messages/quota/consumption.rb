module LineMessaging
  module Messages
    module Quota
      class Consumption
        include Operation

        # @rbs () -> ::Dry::Monads::Result[::Hash[::Symbol, untyped]]
        def call
          Success(request(:get, 'v2/bot/message/quota/consumption'))
        end
      end
    end
  end
end
