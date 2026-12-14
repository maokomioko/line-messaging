module LineMessaging
  module PostbackData
    MAX_BYTES = 300 #: ::Integer

    # Encodes non-blank key/value pairs as URL form data and enforces LINE's 300-byte postback data limit.
    # @rbs (::Hash[::Symbol | ::String, untyped] params) -> ::String
    def self.encode(params)
      pairs = params.each_with_object([]) do |(key, value), acc|
        next if value.nil?

        str = value.to_s
        next if str.empty?

        acc << [key.to_s, str]
      end
      raise ArgumentError, 'params: empty' if pairs.empty?

      encoded = URI.encode_www_form(pairs)
      raise ArgumentError, 'data: max_300_bytes' if encoded.bytesize > MAX_BYTES

      encoded
    end

    # Safely decodes a URL form-encoded postback payload into a string-keyed Hash (or nil if blank/malformed).
    # @rbs (::String? raw) -> ::Hash[::String, ::String]?
    def self.decode(raw)
      return if raw.blank?

      URI.decode_www_form(raw).to_h
    rescue ::ArgumentError
      nil
    end
  end
end
