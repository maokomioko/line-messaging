RSpec.describe LineMessaging::RichMenus::Index do
  let(:menus) { [{ richMenuId: 'richmenu-1', name: 'Cleaner' }] }

  before { stub_line(:get, 'v2/bot/richmenu/list', body: { richmenus: menus }) }

  it_behaves_like 'successful call', value: -> { menus }
end
