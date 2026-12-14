module LineMessaging
  module RichMenus
    module Users
      # Unlinks rich menus from 1..500 users in a single request.
      class BulkUnlink
        include Operation

        MAX_USERS = 500 #: ::Integer

        # @rbs (user_ids: ::Array[::String]) -> ::Dry::Monads::Result[::Hash[::Symbol, untyped]]
        def call(user_ids:)
          ids = validate_ids!(:user_ids, user_ids, max: MAX_USERS)

          Success(request(:post, 'v2/bot/richmenu/bulk/unlink', { userIds: ids }))
        end
      end
    end
  end
end
