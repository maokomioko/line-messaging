require 'tempfile'
require_relative '../../../script/live/config'

RSpec.describe Live::Config do
  describe '.load!' do
    it 'loads .env values without overwriting existing env entries' do
      file = Tempfile.new('line-live-env')
      file.write(<<~ENV_FILE)
        # comment
        export LINE_CHANNEL_ID=2001234567
        LINE_CHANNEL_SECRET="secret-from-file"
        LINE_CHANNEL_ACCESS_TOKEN='token-from-file'
      ENV_FILE
      file.close

      env = { 'LINE_CHANNEL_ACCESS_TOKEN' => 'token-from-env' }
      described_class.load!(env_file: file.path, env:)

      expect(LineMessaging.config.channel_id).to eq('2001234567')
      expect(LineMessaging.config.channel_secret).to eq('secret-from-file')
      expect(LineMessaging.config.channel_access_token).to eq('token-from-env')
    ensure
      file&.unlink
    end

    it 'clears channel_access_token when stateless is enabled' do
      env = {
        'LINE_CHANNEL_ID' => '2001234567',
        'LINE_CHANNEL_SECRET' => 'secret',
        'LINE_CHANNEL_ACCESS_TOKEN' => 'long-lived'
      }

      described_class.load!(env_file: nil, stateless: true, env:)

      expect(LineMessaging.config.channel_access_token).to be_nil
      expect(LineMessaging.config.channel_id).to eq('2001234567')
    end

    it 'raises ArgumentError when required credentials are missing' do
      expect { described_class.load!(env_file: nil, env: {}) }
        .to raise_error(LineMessaging::ArgumentError, /LINE_CHANNEL_ACCESS_TOKEN/)
    end

    it 'raises ArgumentError when channel_secret is required and missing' do
      env = { 'LINE_CHANNEL_ACCESS_TOKEN' => 'long-lived' }

      expect { described_class.load!(env_file: nil, require_secret: true, env:) }
        .to raise_error(LineMessaging::ArgumentError, /LINE_CHANNEL_SECRET/)
    end
  end
end
