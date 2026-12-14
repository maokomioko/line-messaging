module LineMessaging
  module RichMenus
    module Default
      class Set
        include Operation

        # @rbs (rich_menu_id: ::String) -> ::Dry::Monads::Result[::Hash[::Symbol, untyped]]
        def call(rich_menu_id:)
          argument! rich_menu_id: :required if rich_menu_id.blank?

          Success(request(:post, "v2/bot/user/all/richmenu/#{escape(rich_menu_id)}"))
        end
      end
    end
  end
end
