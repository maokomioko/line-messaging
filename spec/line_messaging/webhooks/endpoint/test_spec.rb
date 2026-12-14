RSpec.describe LineMessaging::Webhooks::Endpoint::Test do
  let(:args) { { endpoint: nil } }

  context 'with valid arguments' do
    it 'posts an empty JSON object when endpoint is omitted' do
      response_body = { success: true, statusCode: 200, reason: 'OK' }
      stub_line(:post, 'v2/bot/channel/webhook/test', body: response_body)

      expect(result).to be_success_monad
      expect(result.value!).to eq(response_body)
      expect(a_line_request(:post, 'v2/bot/channel/webhook/test', body: {})).to have_been_made.once
    end
  end

  context 'with invalid arguments' do
    it_behaves_like 'failed call', message: 'endpoint: https_required', endpoint: 'http://example.com/hook'
  end
end
