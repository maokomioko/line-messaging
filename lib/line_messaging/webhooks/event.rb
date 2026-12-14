module LineMessaging
  module Webhooks
    # Structured reader for a single LINE webhook event hash (accepts symbol- or string-keyed hashes).
    class Event
      SOURCE_USER = 'user'.freeze #: ::String
      SOURCE_GROUP = 'group'.freeze #: ::String
      SOURCE_ROOM = 'room'.freeze #: ::String

      attr_reader :raw

      # @rbs (::Hash[::Symbol | ::String, untyped] raw) -> void
      def initialize(raw)
        @raw = raw.is_a?(Hash) ? raw.deep_stringify_keys : {}
      end

      # @rbs () -> ::String?
      def type
        @raw['type'].presence
      end

      # @rbs () -> ::String?
      def mode
        @raw['mode'].presence
      end

      # @rbs () -> bool
      def standby?
        mode == 'standby'
      end

      # @rbs () -> bool
      def active?
        !standby?
      end

      # @rbs () -> ::String?
      def webhook_event_id
        @raw['webhookEventId'].presence
      end

      # @rbs () -> bool
      def redelivery?
        @raw.dig('deliveryContext', 'isRedelivery') == true
      end

      # @rbs () -> ::Integer?
      def timestamp_ms
        raw_ts = @raw['timestamp']
        raw_ts.is_a?(Numeric) ? raw_ts.to_i : nil
      end

      # @rbs () -> ::Time?
      def occurred_at
        ms = timestamp_ms
        return if ms.nil?

        ::Time.at(ms / 1000.0).utc
      end

      # @rbs () -> ::String?
      def source_type
        @raw.dig('source', 'type').presence
      end

      # @rbs () -> ::String?
      def user_id
        @raw.dig('source', 'userId').presence
      end

      # @rbs () -> ::String?
      def group_id
        @raw.dig('source', 'groupId').presence
      end

      # @rbs () -> ::String?
      def room_id
        @raw.dig('source', 'roomId').presence
      end

      # Returns groupId for group chats, userId for 1:1 chats, or roomId for multi-person rooms.
      # @rbs () -> ::String?
      def chat_id
        case source_type
        when SOURCE_GROUP then group_id
        when SOURCE_USER then user_id
        when SOURCE_ROOM then room_id
        end
      end

      # @rbs () -> bool
      def direct?
        source_type == SOURCE_USER
      end

      # @rbs () -> bool
      def group?
        source_type == SOURCE_GROUP
      end

      # @rbs () -> bool
      def room?
        source_type == SOURCE_ROOM
      end

      # @rbs () -> ::String?
      def reply_token
        @raw['replyToken'].presence
      end

      # @rbs () -> ::String?
      def mark_as_read_token
        @raw.dig('message', 'markAsReadToken').presence
      end

      # @rbs () -> ::String?
      def postback_data
        @raw.dig('postback', 'data').presence
      end

      # @rbs () -> ::Hash[::String, untyped]
      def postback_params
        params = @raw.dig('postback', 'params')
        params.is_a?(Hash) ? params : {}
      end

      # @rbs () -> ::String?
      def postback_time
        postback_params['time'].presence
      end

      # @rbs () -> ::String?
      def message_id
        @raw.dig('message', 'id').presence
      end

      # @rbs () -> ::String?
      def message_type
        @raw.dig('message', 'type').presence
      end

      # @rbs () -> ::String?
      def message_text
        text = @raw.dig('message', 'text')
        text.is_a?(String) ? text : nil
      end

      # @rbs () -> ::String?
      def quote_token
        @raw.dig('message', 'quoteToken').presence
      end

      # @rbs () -> ::String?
      def quoted_message_id
        @raw.dig('message', 'quotedMessageId').presence
      end

      # @rbs () -> bool
      def self_mentioned?
        mentionees = @raw.dig('message', 'mention', 'mentionees')
        return false unless mentionees.is_a?(Array)

        mentionees.any? { |entry| entry.is_a?(Hash) && entry['isSelf'] == true }
      end
    end
  end
end
