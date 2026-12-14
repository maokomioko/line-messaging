module LineMessaging
  module Groups
    module Members
      module Count
        # Returns the number of users in a group chat (works on unverified official accounts too).
        class Show
          include Operation

          # @rbs (group_id: ::String) -> ::Dry::Monads::Result[::Hash[::Symbol, untyped]]
          def call(group_id:)
            argument! group_id: :required if group_id.blank?

            Success(request(:get, "v2/bot/group/#{escape(group_id)}/members/count"))
          end
        end
      end
    end
  end
end
