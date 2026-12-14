RSpec.describe LineMessaging::Webhooks::Verify do
  let(:args) { { headers:, body: } }
  let(:body) { '{"destination":"U123","events":[]}' }
  let(:signature) { LineMessaging::Webhooks.signature(body:, secret: LINE_TEST_CHANNEL_SECRET) }
  let(:headers) { { 'X-Line-Signature' => signature } }

  context 'with valid arguments' do
    it_behaves_like 'successful call', value: true

    context 'with Rack headers' do
      let(:headers) { { 'HTTP_X_LINE_SIGNATURE' => signature } }

      it_behaves_like 'successful call', value: true
    end

    context 'with lowercase header' do
      let(:headers) { { 'x-line-signature' => signature } }

      it_behaves_like 'successful call', value: true
    end

    context 'with mixed-case header' do
      let(:headers) { { 'X-line-signature' => signature } }

      it_behaves_like 'successful call', value: true
    end

    it_behaves_like 'failed call', failure_class: LineMessaging::Error, message: 'Missing LINE signature header', headers: {}
    it_behaves_like 'failed call', failure_class: LineMessaging::Error, message: 'LINE signature does not match', headers: { 'X-Line-Signature' => 'invalid-signature' }

    context 'when channel_secret is not configured' do
      before { LineMessaging.config.channel_secret = nil }

      it_behaves_like 'failed call', failure_class: LineMessaging::Error, message: 'LINE channel secret is not configured'
    end
  end

  context 'with invalid arguments' do
    it_behaves_like 'failed call', message: 'headers: required', headers: nil
    it_behaves_like 'failed call', message: 'body: required', body: { events: [] }
  end
end
