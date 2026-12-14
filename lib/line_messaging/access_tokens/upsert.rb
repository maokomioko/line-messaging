module LineMessaging
  module AccessTokens
    class Upsert
      include Operation

      REFRESH_WINDOW = 2.minutes #: untyped

      @lock_guard = Mutex.new
      @slot_locks = {}

      # @rbs (::String slot_key) -> ::Mutex
      def self.slot_lock(slot_key)
        @lock_guard.synchronize { @slot_locks[slot_key] ||= Mutex.new }
      end

      # @rbs (?force: bool) -> ::Dry::Monads::Result[untyped]
      def call(force: false)
        static_token = ::LineMessaging.config.channel_access_token
        return Success(MemoryTokenStore::Token.new(access_token: static_token)) if static_token.present?

        slot_key = ::LineMessaging.token_slot_key
        unless force
          token = store.read(slot_key)
          return Success(token) if fresh?(token)
        end

        Success(refresh_under_lock(slot_key, force:))
      end

      private

      # @rbs () -> untyped
      def store
        ::LineMessaging.config.token_store
      end

      # @rbs (untyped token) -> bool
      def fresh?(token)
        return false unless token&.expires_at

        token.expires_at > Time.now + REFRESH_WINDOW
      end

      # Prevents concurrent threads from minting duplicate stateless tokens inside the refresh window.
      # A failed mint keeps the stored token while it is still valid, unless the caller forced a refresh.
      # @rbs (::String slot_key, force: bool) -> untyped
      def refresh_under_lock(slot_key, force:)
        self.class.slot_lock(slot_key).synchronize do
          return mint(slot_key) if force

          token = store.read(slot_key)
          return token if fresh?(token)

          begin
            mint(slot_key)
          rescue Error, Faraday::Error
            raise if token.nil?

            token
          end
        end
      end

      # @rbs (::String slot_key) -> untyped
      def mint(slot_key)
        config = ::LineMessaging.config
        error! 'LINE channel_id and channel_secret are not configured' if config.channel_id.blank? || config.channel_secret.blank?

        body = Stateless::Create.new.call!(channel_id: config.channel_id, channel_secret: config.channel_secret).value!
        expires_at = body[:expires_in].to_i.seconds.from_now

        store.save(slot_key:, access_token: body[:access_token], expires_at:)
      end
    end
  end
end
