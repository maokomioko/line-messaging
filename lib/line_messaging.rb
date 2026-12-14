require 'active_support'
require 'active_support/core_ext'
require 'active_support/security_utils'
require 'base64'
require 'dry/monads'
require 'faraday'
require 'faraday/retry'
require 'oj'
require 'openssl'
require 'uri'

require_relative 'line_messaging/error'
require_relative 'line_messaging/operation'

Dir.glob('line_messaging/**/*.rb', base: __dir__).sort.each { |path| require_relative path }

module LineMessaging
  class << self
    # @rbs () { (Config) -> void } -> void
    def configure
      yield(config)
    end

    # @rbs () -> Config
    def config
      Fiber[:line_messaging__config] || (@config ||= Config.new)
    end

    # Temporarily overrides configuration for the current fiber without mutating global settings.
    # @rbs (**untyped overrides) { () -> untyped } -> untyped
    def with_config(**overrides)
      previous = Fiber[:line_messaging__config]
      scoped = config.dup
      overrides.each { |key, value| scoped.public_send("#{key}=", value) }
      Fiber[:line_messaging__config] = scoped

      yield
    ensure
      Fiber[:line_messaging__config] = previous
    end
  end
end
