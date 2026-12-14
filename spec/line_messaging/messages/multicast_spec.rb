RSpec.describe LineMessaging::Messages::Multicast do
  let(:args) { { to: %w[U1 U2], messages:, retry_key: } }
  let(:messages) { [LineMessaging::UI.text('Hello team')] }
  let(:retry_key) { '123e4567-e89b-12d3-a456-426614174000' }

  context 'with valid arguments' do
    it 'posts to the multicast endpoint with X-Line-Retry-Key' do
      stub_line(:post, 'v2/bot/message/multicast')
      expected = { to: %w[U1 U2], messages:, notificationDisabled: false }

      expect(result).to be_success_monad
      expect(result.value!).to eq({})
      expect(a_line_request(:post, 'v2/bot/message/multicast', body: expected, headers: { 'X-Line-Retry-Key' => retry_key })).to have_been_made.once
    end
  end

  context 'with invalid arguments' do
    it_behaves_like 'failed call', message: 'to: required', to: []
    it_behaves_like 'failed call', message: 'to: too_many', to: Array.new(501) { |index| "U#{index}" }
    it_behaves_like 'failed call', message: 'to: invalid', to: ['U1', '']
  end
end
