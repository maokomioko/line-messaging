module LineMessaging
  module Messages
    module Content
      module Preview
        # Downloads the JPEG preview thumbnail for a user-sent image or video via api-data.line.me.
        class Show
          include Operation

          # @rbs (message_id: ::String) -> ::Dry::Monads::Result[::LineMessaging::binary_content]
          def call(message_id:)
            argument! message_id: :required if message_id.blank?

            Success(download("v2/bot/message/#{escape(message_id)}/content/preview"))
          end
        end
      end
    end
  end
end
