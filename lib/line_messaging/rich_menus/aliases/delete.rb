module LineMessaging
  module RichMenus
    module Aliases
      class Delete
        include Operation

        # @rbs (rich_menu_alias_id: ::String) -> ::Dry::Monads::Result[::Hash[::Symbol, untyped]]
        def call(rich_menu_alias_id:)
          argument! rich_menu_alias_id: :required if rich_menu_alias_id.blank?

          Success(request(:delete, "v2/bot/richmenu/alias/#{escape(rich_menu_alias_id)}"))
        end
      end
    end
  end
end
