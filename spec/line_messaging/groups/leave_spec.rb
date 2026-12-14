RSpec.describe LineMessaging::Groups::Leave do
  let(:args) { { group_id: 'C123' } }

  context 'with valid arguments' do
    before { stub_line(:post, 'v2/bot/group/C123/leave') }

    it_behaves_like 'successful call', value: {}
  end

  context 'with invalid arguments' do
    it_behaves_like 'failed call', message: 'group_id: required', group_id: ''
  end
end
