module LineMessaging
  class Config
    attr_accessor :channel_id,
                  :channel_secret,
                  :channel_access_token,
                  :token_store,
                  :rate_limiter,
                  :rate_limit,
                  :rate_interval,
                  :base_url,
                  :data_base_url,
                  :timeout,
                  :open_timeout,
                  :retries,
                  :adapter

    def initialize
      @channel_id = nil
      @channel_secret = nil
      @channel_access_token = nil
      @token_store = MemoryTokenStore.new
      @rate_limiter = MemoryRateLimiter.new
      @rate_limit = RATE_LIMIT
      @rate_interval = RATE_INTERVAL
      @base_url = BASE_URL
      @data_base_url = DATA_BASE_URL
      @timeout = TIMEOUT
      @open_timeout = OPEN_TIMEOUT
      @retries = RETRIES
      @adapter = nil
    end
  end
end
