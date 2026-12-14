RSpec.describe LineMessaging::Groups::Members::Profile::Show do
  let(:args) { { group_id: 'C123', user_id: 'U456' } }
  let(:profile) { { userId: 'U456', displayName: 'Yuki' } }

  context 'with valid arguments' do
    before { stub_line(:get, 'v2/bot/group/C123/member/U456', body: profile) }

    it_behaves_like 'successful call', value: -> { profile }
  end

  context 'with invalid arguments' do
    it_behaves_like 'failed call', message: 'user_id: required', user_id: ''
  end
end
