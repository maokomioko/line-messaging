module LineMessaging
  module UI
    module QuickReply
      MAX_ITEMS = 13 #: ::Integer
      MAX_LABEL = 20 #: ::Integer

      # @rbs (action: ::Hash[::Symbol | ::String, untyped], ?image_url: ::String?) -> ::Hash[::Symbol, untyped]
      def self.item(action:, image_url: nil)
        UI.wire_hash(type: 'action', action:, image_url:)
      end

      # Accepts either QuickReply.item hashes or bare Action hashes (auto-wrapped as type: 'action').
      # @rbs (*(::Hash[::Symbol | ::String, untyped] | ::Array[::Hash[::Symbol | ::String, untyped]]) items) -> ::Hash[::Symbol, untyped]
      def self.build(*items)
        flat = items.flatten(1)
        raise ArgumentError, 'items: empty' if flat.empty?
        raise ArgumentError, 'items: max_13' if flat.size > MAX_ITEMS

        { items: flat.map { |entry| entry[:type] == 'action' ? UI.wire_hash(entry) : item(action: entry) } }
      end
    end
  end
end
