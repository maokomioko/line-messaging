RSpec.describe LineMessaging::RichMenus::Aliases::Create do
  let(:args) { { rich_menu_alias_id: 'cleaner-main', rich_menu_id: 'richmenu-1' } }

  context 'with valid arguments' do
    it 'posts the alias mapping' do
      stub_line(:post, 'v2/bot/richmenu/alias')
      expected = { richMenuAliasId: 'cleaner-main', richMenuId: 'richmenu-1' }

      expect(result).to be_success_monad
      expect(result.value!).to eq({})
      expect(a_line_request(:post, 'v2/bot/richmenu/alias', body: expected)).to have_been_made.once
    end
  end

  context 'with invalid arguments' do
    it_behaves_like 'failed call', message: 'rich_menu_id: required', rich_menu_id: ''
  end
end
