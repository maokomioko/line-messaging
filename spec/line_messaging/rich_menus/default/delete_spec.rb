RSpec.describe LineMessaging::RichMenus::Default::Delete do
  before { stub_line(:delete, 'v2/bot/user/all/richmenu') }

  it_behaves_like 'successful call', value: {}
end
