module LineMessaging
  module UI
    module Actions
      DATETIME_MODES = %w[date time datetime].freeze #: ::Array[::String]
      MAX_POSTBACK_DATA_BYTES = 300 #: ::Integer
      MAX_DISPLAY_TEXT = 300 #: ::Integer
      MAX_BUTTON_LABEL = 40 #: ::Integer

      # @rbs (data: ::String, ?label: ::String?, ?display_text: ::String?, ?input_option: ::String?, ?fill_in_text: ::String?) -> ::Hash[::Symbol, untyped]
      def self.postback(data:, label: nil, display_text: nil, input_option: nil, fill_in_text: nil)
        raise ArgumentError, 'data: required' if data.blank?
        raise ArgumentError, 'data: max_300_bytes' if data.bytesize > MAX_POSTBACK_DATA_BYTES
        raise ArgumentError, 'display_text: max_300' if display_text && display_text.length > MAX_DISPLAY_TEXT

        UI.wire_hash(type: 'postback', label:, data:, display_text:, input_option:, fill_in_text:)
      end

      # @rbs (label: ::String, text: ::String) -> ::Hash[::Symbol, untyped]
      def self.message(label:, text:)
        UI.wire_hash(type: 'message', label:, text:)
      end

      # Works for both standard HTTPS links and LIFF URLs (https://liff.line.me/...).
      # @rbs (uri: ::String, ?label: ::String?, ?alt_uri: ::Hash[::Symbol | ::String, untyped]?) -> ::Hash[::Symbol, untyped]
      def self.uri(uri:, label: nil, alt_uri: nil)
        UI.wire_hash(type: 'uri', label:, uri:, alt_uri:)
      end

      # @rbs (data: ::String, mode: ::Symbol | ::String, ?label: ::String?, ?initial: ::String?, ?max: ::String?, ?min: ::String?) -> ::Hash[::Symbol, untyped]
      def self.datetime_picker(data:, mode:, label: nil, initial: nil, max: nil, min: nil)
        mode = mode.to_s
        raise ArgumentError, 'data: required' if data.blank?
        raise ArgumentError, 'data: max_300_bytes' if data.bytesize > MAX_POSTBACK_DATA_BYTES
        raise ArgumentError, 'mode: invalid' unless DATETIME_MODES.include?(mode)

        UI.wire_hash(type: 'datetimepicker', label:, data:, mode:, initial:, max:, min:)
      end

      # @rbs (label: ::String) -> ::Hash[::Symbol, untyped]
      def self.camera(label:)
        UI.wire_hash(type: 'camera', label:)
      end

      # @rbs (label: ::String) -> ::Hash[::Symbol, untyped]
      def self.camera_roll(label:)
        UI.wire_hash(type: 'cameraRoll', label:)
      end

      # @rbs (label: ::String) -> ::Hash[::Symbol, untyped]
      def self.location(label:)
        UI.wire_hash(type: 'location', label:)
      end

      # @rbs (rich_menu_alias_id: ::String, data: ::String, ?label: ::String?) -> ::Hash[::Symbol, untyped]
      def self.rich_menu_switch(rich_menu_alias_id:, data:, label: nil)
        UI.wire_hash(type: 'richmenuswitch', label:, rich_menu_alias_id:, data:)
      end

      # @rbs (clipboard_text: ::String, ?label: ::String?) -> ::Hash[::Symbol, untyped]
      def self.clipboard(clipboard_text:, label: nil)
        UI.wire_hash(type: 'clipboard', label:, clipboard_text:)
      end
    end
  end
end
