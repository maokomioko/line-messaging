module LineMessaging
  module Chats
    # Marks messages up to the webhook's markAsReadToken as read (requires chat mode enabled on the OA).
    class MarkAsRead
      include Operation

      # @rbs (mark_as_read_token: ::String) -> ::Dry::Monads::Result[::Hash[::Symbol, untyped]]
      def call(mark_as_read_token:)
        argument! mark_as_read_token: :required if mark_as_read_token.blank?

        Success(request(:post, 'v2/bot/chat/markAsRead', { markAsReadToken: mark_as_read_token.to_s }))
      end
    end
  end
end
