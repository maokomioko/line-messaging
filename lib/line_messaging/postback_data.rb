module LineMessaging
  module PostbackData
    MAX_BYTES = 300 #: ::Integer

    # Skip nil and empty values, preserving false and whitespace. The 300-byte
    # limit applies to the encoded form, including percent escapes.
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

    # Return nil for blank input or a decoder error. Decoding is not validation:
    # repeated keys keep their last value.
    # @rbs (::String? raw) -> ::Hash[::String, ::String]?
    def self.decode(raw)
      return if raw.blank?

      URI.decode_www_form(raw).to_h
    rescue ::ArgumentError
      nil
    end
  end
end
