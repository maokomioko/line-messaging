RSpec.describe LineMessaging::RichMenus::Default::Set do
  let(:args) { { rich_menu_id: 'richmenu-1' } }

  context 'with valid arguments' do
    before { stub_line(:post, 'v2/bot/user/all/richmenu/richmenu-1') }

    it_behaves_like 'successful call', value: {}
  end

  context 'with invalid arguments' do
    it_behaves_like 'failed call', message: 'rich_menu_id: required', rich_menu_id: ''
  end
end
