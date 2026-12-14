module LineMessaging
  module Users
    module LinkToken
      # Issues a 10-minute linkToken used for LINE's Account Link flow.
      class Create
        include Operation

        # @rbs (user_id: ::String) -> ::Dry::Monads::Result[::Hash[::Symbol, untyped]]
        def call(user_id:)
          argument! user_id: :required if user_id.blank?

          Success(request(:post, "v2/bot/user/#{escape(user_id)}/linkToken"))
        end
      end
    end
  end
end
