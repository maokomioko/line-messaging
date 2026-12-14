RSpec.describe LineMessaging::Groups::Summary::Show do
  let(:args) { { group_id: 'C123' } }
  let(:summary) { { groupId: 'C123', groupName: 'Dispatch Team' } }

  context 'with valid arguments' do
    before { stub_line(:get, 'v2/bot/group/C123/summary', body: summary) }

    it_behaves_like 'successful call', value: -> { summary }
  end

  context 'with invalid arguments' do
    it_behaves_like 'failed call', message: 'group_id: required', group_id: ''
  end
end
