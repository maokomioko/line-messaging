RSpec.describe LineMessaging::Groups::Members::Ids::Index do
  let(:args) { { group_id: 'C123', start: 'cursor-2' } }

  context 'with valid arguments' do
    it 'passes start as a query parameter' do
      page = { memberIds: %w[U1 U2], next: 'cursor-3' }
      stub_line(:get, 'v2/bot/group/C123/members/ids', body: page)

      expect(result).to be_success_monad
      expect(result.value!).to eq(page)
      expect(a_line_request(:get, 'v2/bot/group/C123/members/ids', query: { 'start' => 'cursor-2' })).to have_been_made.once
    end
  end

  context 'with invalid arguments' do
    it_behaves_like 'failed call', message: 'group_id: required', group_id: ''
  end
end
