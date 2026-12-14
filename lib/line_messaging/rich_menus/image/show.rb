module LineMessaging
  module RichMenus
    module Image
      class Show
        include Operation

        # @rbs (rich_menu_id: ::String) -> ::Dry::Monads::Result[::LineMessaging::binary_content]
        def call(rich_menu_id:)
          argument! rich_menu_id: :required if rich_menu_id.blank?

          Success(download("v2/bot/richmenu/#{escape(rich_menu_id)}/content"))
        end
      end
    end
  end
end
