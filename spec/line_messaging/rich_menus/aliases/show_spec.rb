RSpec.describe LineMessaging::RichMenus::Aliases::Show do
  let(:args) { { rich_menu_alias_id: 'cleaner-main' } }
  let(:alias_body) { { richMenuAliasId: 'cleaner-main', richMenuId: 'richmenu-1' } }

  context 'with valid arguments' do
    before { stub_line(:get, 'v2/bot/richmenu/alias/cleaner-main', body: alias_body) }

    it_behaves_like 'successful call', value: -> { alias_body }
  end

  context 'with invalid arguments' do
    it_behaves_like 'failed call', message: 'rich_menu_alias_id: required', rich_menu_alias_id: ''
  end
end
