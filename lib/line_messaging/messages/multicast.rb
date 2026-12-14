module LineMessaging
  module Messages
    # Sends up to 5 messages to 1..500 userIds in one request (groups and rooms are not supported).
    class Multicast
      include Operation
      include Messages

      # @rbs (to: ::Array[::String], messages: ::Array[::Hash[::Symbol | ::String, untyped]], ?retry_key: ::String?, ?notification_disabled: bool) -> ::Dry::Monads::Result[::Hash[::Symbol, untyped]]
      def call(to:, messages:, retry_key: nil, notification_disabled: false)
        recipients = validate_ids!(:to, to, max: MAX_MULTICAST_RECIPIENTS)

        Success(deliver('v2/bot/message/multicast', messages:, retry_key:, notification_disabled:, to: recipients))
      end
    end
  end
end
