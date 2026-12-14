RSpec.describe LineMessaging::Chats::MarkAsRead do
  let(:args) { { mark_as_read_token: 'read-token-123' } }

  context 'with valid arguments' do
    it 'posts markAsReadToken' do
      stub_line(:post, 'v2/bot/chat/markAsRead')

      expect(result).to be_success_monad
      expect(result.value!).to eq({})
      expect(a_line_request(:post, 'v2/bot/chat/markAsRead', body: { markAsReadToken: 'read-token-123' })).to have_been_made.once
    end
  end

  context 'with invalid arguments' do
    it_behaves_like 'failed call', message: 'mark_as_read_token: required', mark_as_read_token: ''
  end
end
