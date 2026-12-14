module LineMessaging
  module RichMenus
    module Aliases
      class Update
        include Operation

        # @rbs (rich_menu_alias_id: ::String, rich_menu_id: ::String) -> ::Dry::Monads::Result[::Hash[::Symbol, untyped]]
        def call(rich_menu_alias_id:, rich_menu_id:)
          argument! rich_menu_alias_id: :required if rich_menu_alias_id.blank?
          argument! rich_menu_id: :required if rich_menu_id.blank?

          Success(request(:post, "v2/bot/richmenu/alias/#{escape(rich_menu_alias_id)}", { richMenuId: rich_menu_id.to_s }))
        end
      end
    end
  end
end
