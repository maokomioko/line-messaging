module LineMessaging
  module Groups
    module Members
      module Ids
        # Returns a page of memberIds for a verified or premium LINE Official Account group.
        class Index
          include Operation

          # @rbs (group_id: ::String, ?start: ::String?) -> ::Dry::Monads::Result[::Hash[::Symbol, untyped]]
          def call(group_id:, start: nil)
            argument! group_id: :required if group_id.blank?

            Success(request(:get, "v2/bot/group/#{escape(group_id)}/members/ids", query: start.present? ? { start: } : nil))
          end
        end
      end
    end
  end
end
