RSpec.describe LineMessaging::Webhooks::Endpoint::Update do
  let(:args) { { endpoint: 'https://example.com/webhooks/line' } }

  context 'with valid arguments' do
    it 'sends PUT with the endpoint' do
      stub_line(:put, 'v2/bot/channel/webhook/endpoint')

      expect(result).to be_success_monad
      expect(result.value!).to eq({})
      expect(a_line_request(:put, 'v2/bot/channel/webhook/endpoint', body: { endpoint: 'https://example.com/webhooks/line' })).to have_been_made.once
    end
  end

  context 'with invalid arguments' do
    it_behaves_like 'failed call', message: 'endpoint: required', endpoint: ''
    it_behaves_like 'failed call', message: 'endpoint: https_required', endpoint: 'http://example.com/webhooks/line'
  end
end
