module LineMessaging
  module RichMenus
    module Image
      CONTENT_TYPES = %w[image/jpeg image/png].freeze #: ::Array[::String]

      # Uploads a JPEG or PNG background image (<= 1 MB) for a rich menu via api-data.line.me.
      class Upload
        include Operation

        # @rbs (rich_menu_id: ::String, content: ::String, content_type: ::String) -> ::Dry::Monads::Result[bool]
        def call(rich_menu_id:, content:, content_type:)
          argument! rich_menu_id: :required if rich_menu_id.blank?
          argument! content: :required unless content.is_a?(String) && content.bytesize.positive?
          argument! content_type: :unsupported_media_type unless CONTENT_TYPES.include?(content_type.to_s)

          data_request(:post, "v2/bot/richmenu/#{escape(rich_menu_id)}/content", content, headers: { 'Content-Type' => content_type.to_s })

          Success(true)
        end
      end
    end
  end
end
