RSpec.describe LineMessaging::Messages::Broadcast do
  let(:args) { { messages:, retry_key: '123e4567-e89b-12d3-a456-426614174000' } }
  let(:messages) { [LineMessaging::UI.text('Announcement')] }

  context 'with valid arguments' do
    it 'posts the broadcast payload' do
      stub_line(:post, 'v2/bot/message/broadcast')

      expect(result).to be_success_monad
      expect(result.value!).to eq({})
      expect(
        a_line_request(
          :post,
          'v2/bot/message/broadcast',
          body: { messages:, notificationDisabled: false },
          headers: { 'X-Line-Retry-Key' => '123e4567-e89b-12d3-a456-426614174000' }
        )
      ).to have_been_made.once
    end
  end
end
