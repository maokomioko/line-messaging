module LineMessaging
  module Messages
    # Sends up to 5 messages proactively to one userId, groupId or roomId.
    class Push
      include Operation
      include Messages

      # @rbs (to: ::String, messages: ::Array[::Hash[::Symbol | ::String, untyped]], ?retry_key: ::String?, ?notification_disabled: bool) -> ::Dry::Monads::Result[::Hash[::Symbol, untyped]]
      def call(to:, messages:, retry_key: nil, notification_disabled: false)
        argument! to: :required if to.blank?

        Success(deliver('v2/bot/message/push', messages:, retry_key:, notification_disabled:, to: to.to_s))
      end
    end
  end
end
