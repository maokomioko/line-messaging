module LineMessaging
  module Bot
    class Show
      include Operation

      # @rbs () -> ::Dry::Monads::Result[::Hash[::Symbol, untyped]]
      def call
        Success(request(:get, 'v2/bot/info'))
      end
    end
  end
end
