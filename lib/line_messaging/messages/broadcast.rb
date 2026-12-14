module LineMessaging
  module Messages
    # Sends up to 5 messages to every user who has added the official account as a friend.
    class Broadcast
      include Operation
      include Messages

      # @rbs (messages: ::Array[::Hash[::Symbol | ::String, untyped]], ?retry_key: ::String?, ?notification_disabled: bool) -> ::Dry::Monads::Result[::Hash[::Symbol, untyped]]
      def call(messages:, retry_key: nil, notification_disabled: false)
        Success(deliver('v2/bot/message/broadcast', messages:, retry_key:, notification_disabled:))
      end
    end
  end
end
