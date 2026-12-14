RSpec.describe LineMessaging::RichMenus::Aliases::Update do
  let(:args) { { rich_menu_alias_id: 'cleaner-main', rich_menu_id: 'richmenu-2' } }

  context 'with valid arguments' do
    it 'posts the updated richMenuId' do
      stub_line(:post, 'v2/bot/richmenu/alias/cleaner-main')

      expect(result).to be_success_monad
      expect(result.value!).to eq({})
      expect(a_line_request(:post, 'v2/bot/richmenu/alias/cleaner-main', body: { richMenuId: 'richmenu-2' })).to have_been_made.once
    end
  end

  context 'with invalid arguments' do
    it_behaves_like 'failed call', message: 'rich_menu_alias_id: required', rich_menu_alias_id: ''
  end
end
