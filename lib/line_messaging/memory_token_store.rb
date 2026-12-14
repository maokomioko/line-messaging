module LineMessaging
  class MemoryTokenStore
    class Token
      attr_reader :access_token, :expires_at

      # @rbs (access_token: ::String, ?expires_at: ::Time?) -> void
      def initialize(access_token:, expires_at: nil)
        @access_token = access_token
        @expires_at = expires_at
      end

      # @rbs () -> bool
      def expired?
        @expires_at.nil? || @expires_at < Time.now
      end
    end

    def initialize
      @tokens = {}
      @mutex = Mutex.new
    end

    # @rbs (::String slot_key) -> Token?
    def read(slot_key)
      @mutex.synchronize do
        token = @tokens[slot_key]

        token if token && !token.expired?
      end
    end

    # @rbs (slot_key: ::String, access_token: ::String, expires_at: ::Time) -> Token
    def save(slot_key:, access_token:, expires_at:)
      @mutex.synchronize do
        @tokens[slot_key] = Token.new(access_token:, expires_at:)
      end
    end
  end
end
