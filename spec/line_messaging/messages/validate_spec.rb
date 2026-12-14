RSpec.describe LineMessaging::Messages::Validate do
  let(:args) { { type: :push, messages: } }
  let(:messages) { [LineMessaging::UI.text('Valid')] }

  context 'with valid arguments' do
    it 'posts messages to the validate endpoint' do
      stub_line(:post, 'v2/bot/message/validate/push')

      expect(result).to be_success_monad
      expect(result.value!).to eq({})
      expect(a_line_request(:post, 'v2/bot/message/validate/push', body: { messages: })).to have_been_made.once
    end
  end

  context 'with invalid arguments' do
    it_behaves_like 'failed call', message: 'type: invalid', type: :narrowcast
  end
end
