RSpec.describe LineMessaging::Webhooks::Endpoint::Show do
  let(:endpoint) { { endpoint: 'https://example.com/webhooks/line', active: true } }

  before { stub_line(:get, 'v2/bot/channel/webhook/endpoint', body: endpoint) }

  it_behaves_like 'successful call', value: -> { endpoint }
end
