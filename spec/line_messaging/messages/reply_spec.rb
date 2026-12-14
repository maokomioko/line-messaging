RSpec.describe LineMessaging::Messages::Reply do
  let(:args) { { reply_token: 'reply-token-123', messages: [LineMessaging::UI.text('Confirmed')], notification_disabled: false } }

  context 'with valid arguments' do
    it 'posts the reply payload to LINE' do
      response_body = { sentMessages: [{ id: '1', quoteToken: 'qt-1' }] }
      stub_line(:post, 'v2/bot/message/reply', body: response_body)
      expected = {
        replyToken: 'reply-token-123',
        messages: [{ type: 'text', text: 'Confirmed' }],
        notificationDisabled: false
      }

      expect(result).to be_success_monad
      expect(result.value!).to eq(response_body)
      expect(a_line_request(:post, 'v2/bot/message/reply', body: expected)).to have_been_made.once
    end
  end

  context 'with invalid arguments' do
    it_behaves_like 'failed call', message: 'reply_token: required', reply_token: ' '
    it_behaves_like 'failed call', message: 'messages: required', messages: []
    it_behaves_like 'failed call', message: 'messages: max_5', messages: Array.new(6) { LineMessaging::UI.text('Hi') }
    it_behaves_like 'failed call', message: 'messages: invalid', messages: [{}]
  end
end
