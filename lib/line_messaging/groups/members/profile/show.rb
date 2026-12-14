module LineMessaging
  module Groups
    module Members
      module Profile
        class Show
          include Operation

          # @rbs (group_id: ::String, user_id: ::String) -> ::Dry::Monads::Result[::Hash[::Symbol, untyped]]
          def call(group_id:, user_id:)
            argument! group_id: :required if group_id.blank?
            argument! user_id: :required if user_id.blank?

            Success(request(:get, "v2/bot/group/#{escape(group_id)}/member/#{escape(user_id)}"))
          end
        end
      end
    end
  end
end
