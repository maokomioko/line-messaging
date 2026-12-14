module LineMessaging
  module Users
    module Profile
      class Show
        include Operation

        # @rbs (user_id: ::String) -> ::Dry::Monads::Result[::Hash[::Symbol, untyped]]
        def call(user_id:)
          argument! user_id: :required if user_id.blank?

          Success(request(:get, "v2/bot/profile/#{escape(user_id)}"))
        end
      end
    end
  end
end
