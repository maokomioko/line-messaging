RSpec.describe LineMessaging::RichMenus::Aliases::Index do
  let(:aliases) { [{ richMenuAliasId: 'cleaner-main', richMenuId: 'richmenu-1' }] }

  before { stub_line(:get, 'v2/bot/richmenu/alias/list', body: { aliases: }) }

  it_behaves_like 'successful call', value: -> { aliases }
end
