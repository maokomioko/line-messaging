module LineMessaging
  class MemoryRateLimiter
    def initialize
      @windows = {}
      @mutex = Mutex.new
    end

    # @rbs (key: ::Symbol, threshold: ::Integer, interval: untyped) -> void
    def throttle!(key:, threshold:, interval:)
      @mutex.synchronize do
        now = Time.now
        entry = (@windows[key] ||= [now, 0])

        if now >= entry[0] + interval
          entry[0] = now
          entry[1] = 0
        end

        raise ThrottledError.new(key:, threshold:, interval:, retry_after: (entry[0] + interval) - now) if entry[1] >= threshold

        entry[1] += 1
      end
    end
  end
end
