RSpec.describe LineMessaging::RichMenus::Show do
  let(:args) { { rich_menu_id: 'richmenu-1' } }
  let(:menu) { { richMenuId: 'richmenu-1', name: 'Cleaner' } }

  context 'with valid arguments' do
    before { stub_line(:get, 'v2/bot/richmenu/richmenu-1', body: menu) }

    it_behaves_like 'successful call', value: -> { menu }
  end

  context 'with invalid arguments' do
    it_behaves_like 'failed call', message: 'rich_menu_id: required', rich_menu_id: ''
  end
end
