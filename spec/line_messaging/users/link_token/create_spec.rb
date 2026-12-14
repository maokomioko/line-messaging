RSpec.describe LineMessaging::Users::LinkToken::Create do
  let(:args) { { user_id: 'U123' } }
  let(:token_body) { { linkToken: 'nm2sGFwyjvfLbMo6w7W24SQ3' } }

  context 'with valid arguments' do
    before { stub_line(:post, 'v2/bot/user/U123/linkToken', body: token_body) }

    it_behaves_like 'successful call', value: -> { token_body }
  end

  context 'with invalid arguments' do
    it_behaves_like 'failed call', message: 'user_id: required', user_id: ''
  end
end
