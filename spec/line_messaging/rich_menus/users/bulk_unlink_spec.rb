RSpec.describe LineMessaging::RichMenus::Users::BulkUnlink do
  let(:args) { { user_ids: %w[U1 U2] } }

  context 'with valid arguments' do
    it 'posts userIds' do
      stub_line(:post, 'v2/bot/richmenu/bulk/unlink')

      expect(result).to be_success_monad
      expect(result.value!).to eq({})
      expect(a_line_request(:post, 'v2/bot/richmenu/bulk/unlink', body: { userIds: %w[U1 U2] })).to have_been_made.once
    end
  end

  context 'with invalid arguments' do
    it_behaves_like 'failed call', message: 'user_ids: required', user_ids: []
    it_behaves_like 'failed call', message: 'user_ids: too_many', user_ids: Array.new(501) { |i| "U#{i}" }
    it_behaves_like 'failed call', message: 'user_ids: invalid', user_ids: ['U1', '']
  end
end
