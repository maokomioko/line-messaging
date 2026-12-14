RSpec.describe LineMessaging::RichMenus::Aliases::Delete do
  let(:args) { { rich_menu_alias_id: 'cleaner-main' } }

  context 'with valid arguments' do
    before { stub_line(:delete, 'v2/bot/richmenu/alias/cleaner-main') }

    it_behaves_like 'successful call', value: {}
  end

  context 'with invalid arguments' do
    it_behaves_like 'failed call', message: 'rich_menu_alias_id: required', rich_menu_alias_id: ''
  end
end
