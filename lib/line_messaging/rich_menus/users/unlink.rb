module LineMessaging
  module RichMenus
    module Users
      class Unlink
        include Operation

        # @rbs (user_id: ::String) -> ::Dry::Monads::Result[::Hash[::Symbol, untyped]]
        def call(user_id:)
          argument! user_id: :required if user_id.blank?

          Success(request(:delete, "v2/bot/user/#{escape(user_id)}/richmenu"))
        end
      end
    end
  end
end
