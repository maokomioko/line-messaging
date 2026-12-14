module LineMessaging
  module RichMenus
    class Show
      include Operation

      # @rbs (rich_menu_id: ::String) -> ::Dry::Monads::Result[::Hash[::Symbol, untyped]]
      def call(rich_menu_id:)
        argument! rich_menu_id: :required if rich_menu_id.blank?

        Success(request(:get, "v2/bot/richmenu/#{escape(rich_menu_id)}"))
      end
    end
  end
end
