RSpec.describe LineMessaging::RichMenus::Default::Show do
  before { stub_line(:get, 'v2/bot/user/all/richmenu', body: { richMenuId: 'richmenu-1' }) }

  it_behaves_like 'successful call', value: { richMenuId: 'richmenu-1' }
end
