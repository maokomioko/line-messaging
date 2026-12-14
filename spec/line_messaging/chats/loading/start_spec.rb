RSpec.describe LineMessaging::Chats::Loading::Start do
  let(:args) { { chat_id: 'U123', loading_seconds: 15 } }

  context 'with valid arguments' do
    it 'posts chatId and loadingSeconds' do
      stub_line(:post, 'v2/bot/chat/loading/start', status: 202)

      expect(result).to be_success_monad
      expect(result.value!).to eq({})
      expect(a_line_request(:post, 'v2/bot/chat/loading/start', body: { chatId: 'U123', loadingSeconds: 15 })).to have_been_made.once
    end
  end

  context 'with invalid arguments' do
    it_behaves_like 'failed call', message: 'loading_seconds: invalid', loading_seconds: 7
  end
end
