RSpec.describe LineMessaging::AccessTokens::Upsert do
  context 'when a long-lived channel_access_token is configured' do
    it 'returns it directly without calling LINE' do
      expect(result).to be_success_monad
      expect(result.value!.access_token).to eq('test-channel-access-token')
      expect(a_line_request(:post, 'oauth2/v3/token')).not_to have_been_made
    end
  end

  context 'when using stateless v3 token minting' do
    before do
      LineMessaging.config.channel_access_token = nil
      stub_line(
        :post,
        'oauth2/v3/token',
        body: { access_token: 'minted-token', token_type: 'Bearer', expires_in: 900 }
      )
    end

    def seed_token(access_token, expires_in: 600)
      LineMessaging.config.token_store.save(
        slot_key: 'line_messaging_2000000000',
        access_token:,
        expires_at: Time.now + expires_in
      )
    end

    it 'mints and caches a token in token_store' do
      freeze_time do
        expect(result).to be_success_monad
        expect(result.value!).to have_attributes(access_token: 'minted-token', expires_at: Time.now + 900)
        expect(LineMessaging.config.token_store.read('line_messaging_2000000000').access_token).to eq('minted-token')
      end
    end

    it 'reuses a cached token outside the refresh window' do
      freeze_time do
        seed_token('cached-token')

        expect(result).to be_success_monad
        expect(result.value!.access_token).to eq('cached-token')
        expect(a_line_request(:post, 'oauth2/v3/token')).not_to have_been_made
      end
    end

    it 'refreshes a cached token inside the 2-minute refresh window' do
      freeze_time do
        seed_token('expiring-token', expires_in: 60)

        expect(result).to be_success_monad
        expect(result.value!.access_token).to eq('minted-token')
      end
    end

    it 'falls back to a still-valid stored token when minting fails' do
      freeze_time do
        seed_token('still-valid-token', expires_in: 60)
        stub_line(:post, 'oauth2/v3/token', body: { error: 'server_error' }, status: 500)

        expect(result).to be_success_monad
        expect(result.value!.access_token).to eq('still-valid-token')
      end
    end

    it 'mints a fresh token when a custom store returns a token with nil expires_at' do
      custom_store = Class.new do
        def read(_slot_key)
          LineMessaging::MemoryTokenStore::Token.new(access_token: 'unbounded', expires_at: nil)
        end

        def save(access_token:, expires_at:, **)
          LineMessaging::MemoryTokenStore::Token.new(access_token:, expires_at:)
        end
      end.new
      LineMessaging.config.token_store = custom_store

      expect(result).to be_success_monad
      expect(result.value!.access_token).to eq('minted-token')
    end

    it 'serializes concurrent refreshes so only one stateless token is minted' do
      barrier_mutex = Mutex.new
      barrier_cv = ConditionVariable.new
      initial_reads = 0
      backing = LineMessaging::MemoryTokenStore.new

      racy_store = Object.new
      racy_store.define_singleton_method(:read) do |slot_key|
        token = backing.read(slot_key)
        unless token
          barrier_mutex.synchronize do
            initial_reads += 1
            if initial_reads < 2
              barrier_cv.wait(barrier_mutex, 2)
            else
              barrier_cv.broadcast
            end
          end
        end
        token
      end
      racy_store.define_singleton_method(:save) { |**kwargs| backing.save(**kwargs) }

      LineMessaging.config.token_store = racy_store

      threads = Array.new(2) { Thread.new { described_class.new.call } }
      results = threads.map(&:value)

      expect(results).to all(be_success_monad)
      expect(a_line_request(:post, 'oauth2/v3/token')).to have_been_made.once
    end

    context 'when force is true' do
      let(:args) { { force: true } }

      it 'mints a new token even when a cached one is fresh' do
        freeze_time do
          seed_token('cached-token')

          expect(result).to be_success_monad
          expect(result.value!.access_token).to eq('minted-token')
        end
      end

      it 'propagates mint failure instead of falling back to the forced token' do
        freeze_time do
          seed_token('revoked-token')
          stub_line(:post, 'oauth2/v3/token', body: { error: 'server_error' }, status: 500)

          expect(result).to be_failure
          expect(result.failure).to be_a(LineMessaging::ApiError)
        end
      end
    end

    context 'when channel_id and channel_secret are missing' do
      before do
        LineMessaging.config.channel_id = nil
        LineMessaging.config.channel_secret = nil
      end

      it_behaves_like 'failed call', failure_class: LineMessaging::Error, message: 'LINE channel_id and channel_secret are not configured'
    end
  end
end
