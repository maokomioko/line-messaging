module LineMessaging
  module RichMenus
    module Users
      class Link
        include Operation

        # @rbs (user_id: ::String, rich_menu_id: ::String) -> ::Dry::Monads::Result[::Hash[::Symbol, untyped]]
        def call(user_id:, rich_menu_id:)
          argument! user_id: :required if user_id.blank?
          argument! rich_menu_id: :required if rich_menu_id.blank?

          Success(request(:post, "v2/bot/user/#{escape(user_id)}/richmenu/#{escape(rich_menu_id)}"))
        end
      end
    end
  end
end
