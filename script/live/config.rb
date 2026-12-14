module Live
  module Config
    ENV_LINE = /\A(?:export\s+)?([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.*)\z/

    extend self

    def load!(env_file: '.env', stateless: false, require_secret: false, env: ENV)
      load_env_file(env_file, env)
      configure_client(env:, stateless:)
      validate!(stateless:, require_secret:)
    end

    private

    def load_env_file(path, env = ENV)
      return unless path && File.file?(path)

      File.foreach(path) do |raw_line|
        key, value = parse_line(raw_line)
        env[key] ||= value if key
      end
    end

    def parse_line(raw_line)
      line = raw_line.strip
      return if line.empty? || line.start_with?('#')

      match = ENV_LINE.match(line)
      return unless match

      [match[1], unquote(match[2].strip)]
    end

    def unquote(value)
      case value
      when /\A'(.*)'\z/ then Regexp.last_match(1)
      when /\A"(.*)"\z/ then Regexp.last_match(1).gsub('\\n', "\n")
      else value.sub(/\s+#.*\z/, '').strip
      end
    end

    def configure_client(env:, stateless:)
      LineMessaging.configure do |config|
        config.channel_id = env['LINE_CHANNEL_ID'].presence
        config.channel_secret = env['LINE_CHANNEL_SECRET'].presence
        config.channel_access_token = stateless ? nil : env['LINE_CHANNEL_ACCESS_TOKEN'].presence
        config.token_store = LineMessaging::MemoryTokenStore.new
        config.rate_limiter = LineMessaging::MemoryRateLimiter.new
      end
    end

    def validate!(stateless:, require_secret:)
      config = LineMessaging.config
      missing = []
      missing << 'LINE_CHANNEL_SECRET' if require_secret && config.channel_secret.blank?
      missing.concat(auth_missing(config, stateless:))
      return if missing.empty?

      raise LineMessaging::ArgumentError, "Missing required env vars: #{missing.uniq.join(', ')}"
    end

    def auth_missing(config, stateless:)
      return [] if !stateless && config.channel_access_token.present?
      return [] if config.channel_id.present? && config.channel_secret.present?
      return ['LINE_CHANNEL_ACCESS_TOKEN (or LINE_CHANNEL_ID + LINE_CHANNEL_SECRET)'] unless stateless

      { 'LINE_CHANNEL_ID' => config.channel_id, 'LINE_CHANNEL_SECRET' => config.channel_secret }.filter_map { |key, value| key if value.blank? }
    end
  end
end
