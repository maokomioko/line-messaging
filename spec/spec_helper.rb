require 'line_messaging'
require 'vcr'
require 'webmock/rspec'
require 'active_support/testing/time_helpers'

Dir[File.expand_path('support/**/*.rb', __dir__)].each { |file| require file }

LINE_TEST_CHANNEL_ID = '2000000000'.freeze
LINE_TEST_CHANNEL_SECRET = 'test-channel-secret'.freeze
LINE_TEST_ACCESS_TOKEN = 'test-channel-access-token'.freeze

VCR.configure do |config|
  config.cassette_library_dir = File.expand_path('fixtures/cassettes', __dir__)
  config.hook_into :webmock
  config.configure_rspec_metadata!
  config.default_cassette_options = {
    allow_unused_http_interactions: false,
    match_requests_on: %i[method uri body]
  }

  config.filter_sensitive_data('Bearer [LINE_ACCESS_TOKEN]') { |interaction| interaction.request.headers['Authorization']&.first }
  config.filter_sensitive_data('[LINE_CHANNEL_ID]') { LineMessaging.config.channel_id }
  config.filter_sensitive_data('[LINE_CHANNEL_SECRET]') { LineMessaging.config.channel_secret }
  config.before_record do |interaction|
    next unless interaction.response.body.is_a?(String)

    interaction.response.body = interaction.response.body
                                           .gsub(/"access_token":\s*"[^"]+"/, '"access_token":"[LINE_ACCESS_TOKEN]"')
                                           .gsub(%r{"endpoint":\s*"https://[^"]+"}, '"endpoint":"https://example.com/webhooks/line"')
                                           .gsub(/"userId":\s*"U[0-9a-f]+"/, '"userId":"U00000000000000000000000000000000"')
  end
end

RSpec.configure do |config|
  config.expect_with(:rspec) { |c| c.syntax = :expect }
  config.disable_monkey_patching!
  config.include ActiveSupport::Testing::TimeHelpers

  config.after { travel_back }

  config.before do
    LineMessaging.reset_request_id
    Fiber[:line_messaging__config] = nil
    LineMessaging.instance_variable_set(:@config, nil)
    LineMessaging.reset_connections!

    LineMessaging.configure do |line|
      line.channel_id = ENV.fetch('LINE_CHANNEL_ID', LINE_TEST_CHANNEL_ID)
      line.channel_secret = ENV.fetch('LINE_CHANNEL_SECRET', LINE_TEST_CHANNEL_SECRET)
      line.channel_access_token = ENV.fetch('LINE_CHANNEL_ACCESS_TOKEN', LINE_TEST_ACCESS_TOKEN)
    end
  end
end
