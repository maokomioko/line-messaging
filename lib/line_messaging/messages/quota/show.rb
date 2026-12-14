module LineMessaging
  module Messages
    module Quota
      class Show
        include Operation

        # @rbs () -> ::Dry::Monads::Result[::Hash[::Symbol, untyped]]
        def call
          Success(request(:get, 'v2/bot/message/quota'))
        end
      end
    end
  end
end
