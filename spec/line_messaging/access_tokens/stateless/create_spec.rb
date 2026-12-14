RSpec.describe LineMessaging::AccessTokens::Stateless::Create do
  context 'with valid arguments' do
    it 'posts form-encoded client_credentials without Authorization header' do
      token_response = { access_token: 'stateless-token', token_type: 'Bearer', expires_in: 900 }
      stub_line(:post, 'oauth2/v3/token', body: token_response)
      expected_body = {
        grant_type: 'client_credentials',
        client_id: '2000000000',
        client_secret: 'test-channel-secret'
      }

      expect(result).to be_success_monad
      expect(result.value!).to eq(token_response)
      expect(a_line_request(:post, 'oauth2/v3/token').with(body: expected_body)).to have_been_made.once
      expect(LineMessaging.last_request_id).to eq('req-123456')
    end
  end

  context 'with invalid arguments' do
    it_behaves_like 'failed call', message: 'channel_id: required', channel_id: nil, channel_secret: 'secret'
    it_behaves_like 'failed call', message: 'channel_secret: required', channel_id: '2000000000', channel_secret: ''
  end
end
