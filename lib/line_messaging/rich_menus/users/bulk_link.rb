module LineMessaging
  module RichMenus
    module Users
      # Links one rich menu to 1..500 users in a single request.
      class BulkLink
        include Operation

        MAX_USERS = 500 #: ::Integer

        # @rbs (rich_menu_id: ::String, user_ids: ::Array[::String]) -> ::Dry::Monads::Result[::Hash[::Symbol, untyped]]
        def call(rich_menu_id:, user_ids:)
          argument! rich_menu_id: :required if rich_menu_id.blank?
          ids = validate_ids!(:user_ids, user_ids, max: MAX_USERS)

          Success(request(:post, 'v2/bot/richmenu/bulk/link', { richMenuId: rich_menu_id.to_s, userIds: ids }))
        end
      end
    end
  end
end
