module LineMessaging
  module RichMenus
    module Users
      class Show
        include Operation

        # @rbs (user_id: ::String) -> ::Dry::Monads::Result[::Hash[::Symbol, untyped]]
        def call(user_id:)
          argument! user_id: :required if user_id.blank?

          Success(request(:get, "v2/bot/user/#{escape(user_id)}/richmenu"))
        end
      end
    end
  end
end
