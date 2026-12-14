module LineMessaging
  module Messages
    module Content
      module Transcoding
        # Checks whether a user-sent video or audio message is ready for download on api-data.line.me.
        class Show
          include Operation

          # @rbs (message_id: ::String) -> ::Dry::Monads::Result[::Hash[::Symbol, untyped]]
          def call(message_id:)
            argument! message_id: :required if message_id.blank?

            Success(request(:get, "v2/bot/message/#{escape(message_id)}/content/transcoding", url: ::LineMessaging.config.data_base_url))
          end
        end
      end
    end
  end
end
