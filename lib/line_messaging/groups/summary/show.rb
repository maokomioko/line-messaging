module LineMessaging
  module Groups
    module Summary
      class Show
        include Operation

        # @rbs (group_id: ::String) -> ::Dry::Monads::Result[::Hash[::Symbol, untyped]]
        def call(group_id:)
          argument! group_id: :required if group_id.blank?

          Success(request(:get, "v2/bot/group/#{escape(group_id)}/summary"))
        end
      end
    end
  end
end
