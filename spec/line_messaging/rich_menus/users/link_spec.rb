RSpec.describe LineMessaging::RichMenus::Users::Link do
  let(:args) { { user_id: 'U123', rich_menu_id: 'richmenu-1' } }

  context 'with valid arguments' do
    before { stub_line(:post, 'v2/bot/user/U123/richmenu/richmenu-1') }

    it_behaves_like 'successful call', value: {}
  end

  context 'with invalid arguments' do
    it_behaves_like 'failed call', message: 'rich_menu_id: required', rich_menu_id: ''
  end
end
