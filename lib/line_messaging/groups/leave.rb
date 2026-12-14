module LineMessaging
  module Groups
    class Leave
      include Operation

      # @rbs (group_id: ::String) -> ::Dry::Monads::Result[::Hash[::Symbol, untyped]]
      def call(group_id:)
        argument! group_id: :required if group_id.blank?

        Success(request(:post, "v2/bot/group/#{escape(group_id)}/leave"))
      end
    end
  end
end
