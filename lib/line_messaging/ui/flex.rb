module LineMessaging
  module UI
    module Flex
      MAX_CAROUSEL_BUBBLES = 12 #: ::Integer

      # @rbs (?body: ::Hash[::Symbol | ::String, untyped]?, ?header: ::Hash[::Symbol | ::String, untyped]?, ?hero: ::Hash[::Symbol | ::String, untyped]?, ?footer: ::Hash[::Symbol | ::String, untyped]?, ?styles: ::Hash[::Symbol | ::String, untyped]?, ?size: ::String?, ?direction: ::String?, ?action: ::Hash[::Symbol | ::String, untyped]?) -> ::Hash[::Symbol, untyped]
      def self.bubble(body: nil, header: nil, hero: nil, footer: nil, styles: nil, size: nil, direction: nil, action: nil)
        UI.wire_hash(type: 'bubble', size:, direction:, header:, hero:, body:, footer:, styles:, action:)
      end

      # @rbs (*(::Hash[::Symbol | ::String, untyped] | ::Array[::Hash[::Symbol | ::String, untyped]]) bubbles) -> ::Hash[::Symbol, untyped]
      def self.carousel(*bubbles)
        flat = bubbles.flatten(1)
        raise ArgumentError, 'contents: empty' if flat.empty?
        raise ArgumentError, 'contents: max_12' if flat.size > MAX_CAROUSEL_BUBBLES

        { type: 'carousel', contents: flat.map { |bubble| UI.wire_hash(bubble) } }
      end

      # @rbs (layout: ::String, contents: ::Array[::Hash[::Symbol | ::String, untyped]], **untyped attrs) -> ::Hash[::Symbol, untyped]
      def self.box(layout:, contents:, **attrs)
        UI.wire_hash(**attrs, type: 'box', layout:, contents:)
      end

      # @rbs (?::String? text, ?contents: ::Array[::Hash[::Symbol | ::String, untyped]]?, **untyped attrs) -> ::Hash[::Symbol, untyped]
      def self.text(text = nil, contents: nil, **attrs)
        raise ArgumentError, 'text: required' if text.nil? && contents.nil?

        UI.wire_hash(**attrs, type: 'text', text:, contents:)
      end

      # @rbs (action: ::Hash[::Symbol | ::String, untyped], ?style: ::String?, ?color: ::String?, ?height: ::String?, **untyped attrs) -> ::Hash[::Symbol, untyped]
      def self.button(action:, style: nil, color: nil, height: nil, **attrs)
        UI.wire_hash(**attrs, type: 'button', action:, style:, color:, height:)
      end

      # @rbs (::String url, **untyped attrs) -> ::Hash[::Symbol, untyped]
      def self.image(url, **attrs)
        UI.wire_hash(**attrs, type: 'image', url:)
      end

      # @rbs (?margin: ::String?, ?color: ::String?) -> ::Hash[::Symbol, untyped]
      def self.separator(margin: nil, color: nil)
        UI.wire_hash(type: 'separator', margin:, color:)
      end

      # @rbs (?flex: ::Integer?) -> ::Hash[::Symbol, untyped]
      def self.filler(flex: nil)
        UI.wire_hash(type: 'filler', flex:)
      end

      # @rbs (::String url, **untyped attrs) -> ::Hash[::Symbol, untyped]
      def self.icon(url, **attrs)
        UI.wire_hash(**attrs, type: 'icon', url:)
      end

      # Arranges Flex components in equal-width horizontal rows, padding an incomplete last row with fillers.
      # @rbs (::Array[::Hash[::Symbol | ::String, untyped]] items, ?columns: ::Integer, ?spacing: ::String, **untyped attrs) -> ::Array[::Hash[::Symbol, untyped]]
      def self.grid(items, columns: 2, spacing: 'sm', **attrs)
        raise ArgumentError, 'columns: positive' unless columns.positive?

        items.each_slice(columns).map do |row|
          padded = row.map { |item| UI.wire_hash(item) }
          (columns - padded.size).times { padded << filler(flex: 1) }

          box(layout: 'horizontal', spacing:, contents: padded, **attrs)
        end
      end

      # @rbs (::String text, **untyped attrs) -> ::Hash[::Symbol, untyped]
      def self.span(text, **attrs)
        UI.wire_hash(**attrs, type: 'span', text:)
      end
    end
  end
end
