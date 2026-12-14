RSpec.describe LineMessaging::RichMenus::Validate do
  let(:args) { { attributes: { size: { width: 2500, height: 843 }, selected: true, name: 'Main', chatBarText: 'Menu', areas: [] } } }

  context 'with valid arguments' do
    before { stub_line(:post, 'v2/bot/richmenu/validate') }

    it_behaves_like 'successful call', value: {}
  end

  context 'with invalid arguments' do
    it_behaves_like 'failed call', message: 'attributes: required', attributes: {}
  end
end
