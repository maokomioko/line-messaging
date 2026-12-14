module LineMessaging
  module Chats
    module Loading
      # Displays a loading indicator in a one-on-one chat (groups and rooms are not supported).
      class Start
        include Operation

        VALID_SECONDS = (5..60).step(5).to_a.freeze #: ::Array[::Integer]

        # @rbs (chat_id: ::String, ?loading_seconds: ::Integer) -> ::Dry::Monads::Result[::Hash[::Symbol, untyped]]
        def call(chat_id:, loading_seconds: 20)
          argument! chat_id: :required if chat_id.blank?
          argument! loading_seconds: :invalid unless VALID_SECONDS.include?(loading_seconds)

          Success(request(:post, 'v2/bot/chat/loading/start', { chatId: chat_id.to_s, loadingSeconds: loading_seconds }))
        end
      end
    end
  end
end
