RSpec.describe LineMessaging::Messages::Push do
  let(:args) { { to: 'U1234567890abcdef', messages: [LineMessaging::UI.text('Can you clean by 12:00?')], retry_key:, notification_disabled: false } }
  let(:retry_key) { '123e4567-e89b-12d3-a456-426614174000' }

  context 'with valid arguments' do
    it 'sends X-Line-Retry-Key and the push payload' do
      response_body = { sentMessages: [{ id: '1', quoteToken: 'qt-1' }] }
      stub_line(:post, 'v2/bot/message/push', body: response_body)
      expected = {
        to: 'U1234567890abcdef',
        messages: [{ type: 'text', text: 'Can you clean by 12:00?' }],
        notificationDisabled: false
      }

      expect(result).to be_success_monad
      expect(result.value!).to eq(response_body)
      expect(a_line_request(:post, 'v2/bot/message/push', body: expected, headers: { 'X-Line-Retry-Key' => retry_key })).to have_been_made.once
    end

    context 'when LINE answers 409 for a duplicate retry key' do
      before { stub_line(:post, 'v2/bot/message/push', body: { message: 'The request has already been accepted.' }, status: 409) }

      it_behaves_like 'failed call', failure_class: LineMessaging::ApiError, message: 'The request has already been accepted.', fatal: false

      it 'flags duplicate_retry_key? on the error' do
        expect(result.failure.duplicate_retry_key?).to be(true)
      end
    end
  end

  context 'with invalid arguments' do
    it_behaves_like 'failed call', message: 'to: required', to: ''
    it_behaves_like 'failed call', message: 'retry_key: invalid_uuid', retry_key: 'not-a-uuid'
  end
end
