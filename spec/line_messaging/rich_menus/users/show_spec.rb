RSpec.describe LineMessaging::RichMenus::Users::Show do
  let(:args) { { user_id: 'U123' } }

  context 'with valid arguments' do
    before { stub_line(:get, 'v2/bot/user/U123/richmenu', body: { richMenuId: 'richmenu-1' }) }

    it_behaves_like 'successful call', value: { richMenuId: 'richmenu-1' }
  end

  context 'with invalid arguments' do
    it_behaves_like 'failed call', message: 'user_id: required', user_id: ''
  end
end
