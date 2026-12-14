module LineMessaging
  module Messages
    # Replies to a webhook event using its single-use replyToken (does not consume push quota).
    class Reply
      include Operation
      include Messages

      # @rbs (reply_token: ::String, messages: ::Array[::Hash[::Symbol | ::String, untyped]], ?notification_disabled: bool) -> ::Dry::Monads::Result[::Hash[::Symbol, untyped]]
      def call(reply_token:, messages:, notification_disabled: false)
        argument! reply_token: :required if reply_token.blank?

        Success(deliver('v2/bot/message/reply', messages:, notification_disabled:, replyToken: reply_token.to_s))
      end
    end
  end
end
