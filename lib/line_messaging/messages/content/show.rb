module LineMessaging
  module Messages
    module Content
      # Downloads binary media (image, video, audio, file) sent by a user via api-data.line.me.
      class Show
        include Operation

        # @rbs (message_id: ::String) -> ::Dry::Monads::Result[::LineMessaging::binary_content]
        def call(message_id:)
          argument! message_id: :required if message_id.blank?

          Success(download("v2/bot/message/#{escape(message_id)}/content"))
        end
      end
    end
  end
end
