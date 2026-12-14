module LineMessaging
  module UI
    MAX_ALT_TEXT = 400 #: ::Integer
    MAX_TEXT = 5_000 #: ::Integer
    CAMEL_KEY = %r{\A[a-z][^_/]*\z} #: ::Regexp
    private_constant :CAMEL_KEY

    # Collapses whitespace and truncates a string to fit LINE character limits.
    # @rbs (untyped text, ::Integer limit, ?omission: ::String) -> ::String
    def self.truncate(text, limit, omission: '…')
      text.to_s.squish.truncate(limit, omission:)
    end

    # Recursively compacts nil hash values and converts snake_case keys to LINE's lowerCamelCase keys.
    # @rbs (::Hash[::Symbol | ::String, untyped] attrs) -> ::Hash[::Symbol, untyped]
    def self.wire_hash(attrs)
      attrs.each_with_object({}) do |(key, value), result|
        next if value.nil?

        wire_key = key.is_a?(Symbol) && CAMEL_KEY.match?(key.name) ? key : key.to_s.camelize(:lower).to_sym
        result[wire_key] = normalize_value(value)
      end
    end

    # @rbs (::String text, ?quick_reply: ::Hash[::Symbol | ::String, untyped]?, ?sender: ::Hash[::Symbol | ::String, untyped]?, ?quote_token: ::String?) -> ::Hash[::Symbol, untyped]
    def self.text(text, quick_reply: nil, sender: nil, quote_token: nil)
      wire_hash(type: 'text', text:, quick_reply:, sender:, quote_token:)
    end

    # @rbs (alt_text: ::String, contents: ::Hash[::Symbol | ::String, untyped], ?quick_reply: ::Hash[::Symbol | ::String, untyped]?, ?sender: ::Hash[::Symbol | ::String, untyped]?) -> ::Hash[::Symbol, untyped]
    def self.flex(alt_text:, contents:, quick_reply: nil, sender: nil)
      raise ArgumentError, 'alt_text: required' if alt_text.blank?
      raise ArgumentError, 'alt_text: max_400' if alt_text.length > MAX_ALT_TEXT

      wire_hash(type: 'flex', alt_text:, contents:, quick_reply:, sender:)
    end

    # @rbs (original_content_url: ::String, preview_image_url: ::String, ?quick_reply: ::Hash[::Symbol | ::String, untyped]?, ?sender: ::Hash[::Symbol | ::String, untyped]?) -> ::Hash[::Symbol, untyped]
    def self.image(original_content_url:, preview_image_url:, quick_reply: nil, sender: nil)
      wire_hash(type: 'image', original_content_url:, preview_image_url:, quick_reply:, sender:)
    end

    # @rbs (title: ::String, address: ::String, latitude: ::Float, longitude: ::Float, ?quick_reply: ::Hash[::Symbol | ::String, untyped]?, ?sender: ::Hash[::Symbol | ::String, untyped]?) -> ::Hash[::Symbol, untyped]
    def self.location(title:, address:, latitude:, longitude:, quick_reply: nil, sender: nil)
      wire_hash(type: 'location', title:, address:, latitude:, longitude:, quick_reply:, sender:)
    end

    # @rbs (package_id: ::String, sticker_id: ::String, ?quick_reply: ::Hash[::Symbol | ::String, untyped]?, ?sender: ::Hash[::Symbol | ::String, untyped]?, ?quote_token: ::String?) -> ::Hash[::Symbol, untyped]
    def self.sticker(package_id:, sticker_id:, quick_reply: nil, sender: nil, quote_token: nil)
      wire_hash(type: 'sticker', package_id:, sticker_id:, quick_reply:, sender:, quote_token:)
    end

    # @rbs (?name: ::String?, ?icon_url: ::String?) -> ::Hash[::Symbol, untyped]
    def self.sender(name: nil, icon_url: nil)
      wire_hash(name:, icon_url:)
    end

    # @rbs (untyped value) -> untyped
    private_class_method def self.normalize_value(value)
      case value
      when Hash then wire_hash(value)
      when Array then value.map { |item| normalize_value(item) }
      else value
      end
    end
  end
end
