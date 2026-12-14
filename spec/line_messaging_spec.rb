RSpec.describe LineMessaging do
  describe '.do_request' do
    it 'sends the Bearer token and records X-Line-Request-Id' do
      stub_line(
        :get,
        'v2/bot/info',
        body: { userId: 'U123' },
        headers: { 'x-line-request-id' => 'req-abc' }
      )

      result = described_class.do_request(:get, 'v2/bot/info')

      expect(result).to be_success_monad
      expect(result.value!.body).to eq(userId: 'U123')
      expect(described_class.last_request_id).to eq('req-abc')
      expect(
        a_line_request(
          :get,
          'v2/bot/info',
          headers: { 'Authorization' => 'Bearer test-channel-access-token' }
        )
      ).to have_been_made.once
    end

    it 'retries transient 503 responses on GET' do
      stub_request(:get, line_pattern('v2/bot/info'))
        .to_return(
          status: 503,
          body: { message: 'Unavailable' }.to_json,
          headers: LineMessagingStubs::JSON_HEADERS
        )
        .then
        .to_return(
          status: 200,
          body: { userId: 'U123' }.to_json,
          headers: LineMessagingStubs::JSON_HEADERS
        )

      result = described_class.do_request(:get, 'v2/bot/info')

      expect(result).to be_success_monad
      expect(a_line_request(:get, 'v2/bot/info')).to have_been_made.twice
    end

    it 'never retries POST requests on 503' do
      stub_line(
        :post,
        'v2/bot/message/push',
        body: { message: 'Unavailable' },
        status: 503
      )

      result = described_class.do_request(
        :post,
        'v2/bot/message/push',
        { to: 'U123', messages: [] }
      )

      expect(result).to be_failure
      expect(result.failure).to be_a(LineMessaging::ApiError)
      expect(a_line_request(:post, 'v2/bot/message/push')).to have_been_made.once
    end

    it 'raises ThrottledError when the rate limiter refuses a call' do
      described_class.config.rate_limit = 1
      stub_line(:get, 'v2/bot/info', body: { userId: 'U123' })

      described_class.do_request(:get, 'v2/bot/info')

      expect { described_class.do_request(:get, 'v2/bot/info') }.to raise_error(LineMessaging::ThrottledError)
      expect(a_line_request(:get, 'v2/bot/info')).to have_been_made.once
    end

    it 'skips rate limiting when rate_limit is nil' do
      described_class.config.rate_limit = nil
      stub_line(:get, 'v2/bot/info', body: { userId: 'U123' })

      2.times { described_class.do_request(:get, 'v2/bot/info') }

      expect(a_line_request(:get, 'v2/bot/info')).to have_been_made.twice
    end

    it 'clears last_request_id before an operation that does not reach LINE' do
      stub_line(:get, 'v2/bot/info', body: { userId: 'U123' }, headers: { 'x-line-request-id' => 'req-prev' })

      LineMessaging::Bot::Show.new.call
      expect(described_class.last_request_id).to eq('req-prev')

      LineMessaging::Users::Profile::Show.new.call(user_id: '')
      expect(described_class.last_request_id).to be_nil
    end

    it 'sets open_timeout on Faraday connections' do
      described_class.config.open_timeout = 3

      expect(described_class.connection.options.open_timeout).to eq(3)
    end

    it 'caches Faraday connections per transport options and supports custom adapters' do
      first = described_class.connection
      second = described_class.connection
      other = described_class.connection(timeout: 5)

      expect(first).to equal(second)
      expect(other).not_to equal(first)

      described_class.reset_connections!
      expect(described_class.connection).not_to equal(first)

      stubs = Faraday::Adapter::Test::Stubs.new do |stub|
        stub.get('/v2/bot/info') { [200, { 'Content-Type' => 'application/json' }, '{"userId":"Ustub"}'] }
      end
      described_class.config.adapter = [:test, stubs]

      expect(described_class.do_request(:get, 'v2/bot/info').value!.body).to eq(userId: 'Ustub')
    end

    it 'force-refreshes a stateless token once and retries on HTTP 401' do
      described_class.config.channel_access_token = nil
      described_class.config.token_store.save(
        slot_key: described_class.token_slot_key,
        access_token: 'stale-stateless-token',
        expires_at: Time.now + 600
      )
      stub_line(:post, 'oauth2/v3/token', body: { access_token: 'fresh-stateless-token', token_type: 'Bearer', expires_in: 900 })
      stub_request(:get, line_pattern('v2/bot/info'))
        .with(headers: { 'Authorization' => 'Bearer stale-stateless-token' })
        .to_return(status: 401, body: { message: 'Authentication failed' }.to_json, headers: LineMessagingStubs::JSON_HEADERS)
      stub_request(:get, line_pattern('v2/bot/info'))
        .with(headers: { 'Authorization' => 'Bearer fresh-stateless-token' })
        .to_return(status: 200, body: { userId: 'U123' }.to_json, headers: LineMessagingStubs::JSON_HEADERS)

      result = described_class.do_request(:get, 'v2/bot/info')

      expect(result).to be_success_monad
      expect(result.value!.body).to eq(userId: 'U123')
      expect(a_line_request(:post, 'oauth2/v3/token')).to have_been_made.once
      expect(a_line_request(:get, 'v2/bot/info')).to have_been_made.twice
    end

    it 'retries stateless 401 at most once and never retries static long-lived tokens on 401' do
      stub_line(:get, 'v2/bot/info', status: 401, body: { message: 'Authentication failed' })

      static_result = described_class.do_request(:get, 'v2/bot/info')
      expect(static_result).to be_failure
      expect(a_line_request(:get, 'v2/bot/info')).to have_been_made.once

      described_class.config.channel_access_token = nil
      stub_line(:post, 'oauth2/v3/token', body: { access_token: 'still-bad', token_type: 'Bearer', expires_in: 900 })
      described_class.config.token_store.save(
        slot_key: described_class.token_slot_key,
        access_token: 'initial-bad',
        expires_at: Time.now + 600
      )

      stateless_result = described_class.do_request(:get, 'v2/bot/info')
      expect(stateless_result).to be_failure
      expect(stateless_result.failure).to be_a(LineMessaging::ApiError).and have_attributes(status: 401)
      expect(a_line_request(:post, 'oauth2/v3/token')).to have_been_made.once
      expect(a_line_request(:get, 'v2/bot/info')).to have_been_made.times(3)
    end
  end

  describe '.with_config' do
    it 'overrides config only within the current fiber and restores it on error' do
      described_class.with_config(channel_id: 'other-channel', channel_access_token: 'other-token') do
        expect(described_class.config.channel_id).to eq('other-channel')
        expect(described_class.config.channel_access_token).to eq('other-token')
      end

      expect(described_class.config.channel_id).to eq(LINE_TEST_CHANNEL_ID)
      expect(described_class.config.channel_access_token).to eq(LINE_TEST_ACCESS_TOKEN)

      expect do
        described_class.with_config(channel_id: 'boom') { raise 'stop' }
      end.to raise_error('stop')

      expect(described_class.config.channel_id).to eq(LINE_TEST_CHANNEL_ID)
    end
  end

  describe '.do_data_request' do
    it 'returns raw binary body without JSON parsing' do
      binary = "\xFF\xD8\xFF\xE0".b
      stub_line_data(
        :get,
        'v2/bot/message/123/content',
        body: binary,
        content_type: 'image/jpeg'
      )

      result = described_class.do_data_request(:get, 'v2/bot/message/123/content')

      expect(result).to be_success_monad
      expect(result.value!.body).to eq(binary)
      expect(described_class.last_request_id).to eq('req-data-123')
    end

    it 'parses JSON error bodies from api-data.line.me into ApiError' do
      stub_line_data(
        :get,
        'v2/bot/message/999/content',
        body: { message: 'Not found' }.to_json,
        status: 404,
        content_type: 'application/json'
      )

      result = described_class.do_data_request(:get, 'v2/bot/message/999/content')

      expect(result).to be_failure
      expect(result.failure).to be_a(LineMessaging::ApiError).and have_attributes(status: 404, message: 'Not found')
    end
  end

  describe '.token_slot_key and .rate_limit_key' do
    it 'uses channel_id when configured and defaults when blank' do
      expect(described_class.token_slot_key).to eq("line_messaging_#{LINE_TEST_CHANNEL_ID}")
      expect(described_class.rate_limit_key).to eq(:"line_messaging_http_limit_#{LINE_TEST_CHANNEL_ID}")

      described_class.config.channel_id = nil

      expect(described_class.token_slot_key).to eq('line_messaging_default')
      expect(described_class.rate_limit_key).to eq(:line_messaging_http_limit_default)
    end
  end

  describe 'Operation#call!' do
    it 'returns Success or raises the wrapped failure' do
      stub_line(:get, 'v2/bot/info', body: { userId: 'U123' })

      expect(LineMessaging::Bot::Show.new.call!).to be_success_monad
      expect { LineMessaging::Users::Profile::Show.new.call!(user_id: '') }.to raise_error(
        LineMessaging::ArgumentError,
        'user_id: required'
      )
    end
  end

  describe 'error classification helpers' do
    def api_error(status:, body: {}, headers: {})
      response = instance_double(Faraday::Response, status:, body:, headers:)
      LineMessaging::ApiError.new(response)
    end

    it 'classifies retryable reads' do
      expect(described_class.retryable_read?(Faraday::TimeoutError.new)).to be(true)
      expect(described_class.retryable_read?(Faraday::ConnectionFailed.new('down'))).to be(true)
      expect(described_class.retryable_read?(api_error(status: 503))).to be(true)
      expect(described_class.retryable_read?(api_error(status: 429, body: { message: 'Rate limit' }))).to be(true)
      expect(described_class.retryable_read?(api_error(status: 429, body: { message: 'You have reached your monthly limit.' }))).to be(false)
      expect(described_class.retryable_read?(api_error(status: 400))).to be(false)
    end

    it 'classifies unapplied writes and unknown deliveries' do
      throttled = LineMessaging::ThrottledError.new(
        key: :k,
        threshold: 1,
        interval: 1,
        retry_after: 1
      )
      rate_limited = api_error(status: 429, body: { message: 'Too many requests' })
      bad_request = api_error(status: 400, body: { message: 'Invalid' })
      duplicate_key = api_error(status: 409, body: { message: 'Conflict' })
      server_error = api_error(status: 500, body: { message: 'Internal error' })
      timeout = Faraday::TimeoutError.new

      expect(described_class.unapplied?(throttled)).to be(true)
      expect(described_class.unapplied?(rate_limited)).to be(true)
      expect(described_class.unapplied?(bad_request)).to be(true)
      expect(described_class.unapplied?(duplicate_key)).to be(false)
      expect(described_class.unapplied?(server_error)).to be(false)

      expect(described_class.delivery_unknown?(server_error)).to be(true)
      expect(described_class.delivery_unknown?(timeout)).to be(true)
      expect(described_class.delivery_unknown?(duplicate_key)).to be(false)
      expect(described_class.delivery_unknown?(bad_request)).to be(false)
    end
  end

  describe LineMessaging::MemoryTokenStore do
    it 'stores tokens until they expire' do
      freeze_time do
        store = described_class.new
        store.save(
          slot_key: 'slot',
          access_token: 'tok',
          expires_at: Time.now + 60
        )

        expect(store.read('slot').access_token).to eq('tok')

        travel 61.seconds

        expect(store.read('slot')).to be_nil
      end
    end
  end

  describe LineMessaging::MemoryRateLimiter do
    it 'resets the window after interval elapses' do
      freeze_time do
        limiter = described_class.new
        limiter.throttle!(key: :test, threshold: 1, interval: 1.second)

        expect { limiter.throttle!(key: :test, threshold: 1, interval: 1.second) }.to raise_error(LineMessaging::ThrottledError)

        travel 2.seconds

        expect { limiter.throttle!(key: :test, threshold: 1, interval: 1.second) }.not_to raise_error
      end
    end
  end
end
