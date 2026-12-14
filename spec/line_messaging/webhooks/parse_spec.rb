RSpec.describe LineMessaging::Webhooks::Parse do
  let(:args) { { headers:, body: } }
  let(:body) do
    {
      destination: 'Ubot123',
      events: [
        {
          type: 'postback',
          webhookEventId: '01HZY123',
          replyToken: 'rt-1',
          source: { type: 'user', userId: 'Ucleaner1' },
          postback: { data: 'req=42&choice=yes' }
        }
      ]
    }.to_json
  end
  let(:headers) { { 'X-Line-Signature' => LineMessaging::Webhooks.signature(body:, secret: LINE_TEST_CHANNEL_SECRET) } }

  context 'with valid arguments' do
    it 'verifies and parses the payload into symbol-keyed events' do
      expect(result).to be_success_monad
      expect(result.value![:destination]).to eq('Ubot123')
      expect(result.value![:events].first[:postback]).to eq(data: 'req=42&choice=yes')
    end

    context 'when JSON is malformed' do
      let(:body) { '{not json' }

      it_behaves_like 'failed call', failure_class: LineMessaging::Error, message: 'Invalid LINE webhook JSON'
    end

    context 'when JSON is not an object' do
      let(:body) { '[]' }

      it_behaves_like 'failed call', failure_class: LineMessaging::Error, message: 'Invalid LINE webhook payload'
    end

    it_behaves_like 'failed call', failure_class: LineMessaging::Error, message: 'LINE signature does not match', headers: { 'X-Line-Signature' => 'wrong' }
  end

  context 'with invalid arguments' do
    it_behaves_like 'failed call', message: 'body: required', body: nil
  end
end
