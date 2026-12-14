RSpec.describe LineMessaging::Users::Profile::Show do
  let(:args) { { user_id: } }
  let(:user_id) { 'U123' }
  let(:profile) { { userId: 'U123', displayName: 'Kenji', language: 'ja' } }

  context 'with valid arguments' do
    before { stub_line(:get, 'v2/bot/profile/U123', body: profile) }

    it_behaves_like 'successful call', value: -> { profile }

    context 'when user_id contains path characters' do
      let(:user_id) { 'U1/../../evil' }

      before { stub_line(:get, 'v2/bot/profile/U1%2F..%2F..%2Fevil', body: profile) }

      it 'escapes the path segment' do
        expect(result).to be_success_monad
        expect(a_line_request(:get, 'v2/bot/profile/U1%2F..%2F..%2Fevil')).to have_been_made.once
      end
    end
  end

  context 'with invalid arguments' do
    it_behaves_like 'failed call', message: 'user_id: required', user_id: ''
  end
end
