RSpec.describe LineMessaging::Groups::Members::Count::Show do
  let(:args) { { group_id: 'C123456' } }

  context 'with valid arguments' do
    before { stub_line(:get, 'v2/bot/group/C123456/members/count', body: { count: 4 }) }

    it_behaves_like 'successful call', value: { count: 4 }
  end

  context 'with invalid arguments' do
    it_behaves_like 'failed call', message: 'group_id: required', group_id: ''
  end
end
