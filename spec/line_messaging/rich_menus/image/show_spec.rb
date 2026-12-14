RSpec.describe LineMessaging::RichMenus::Image::Show do
  let(:args) { { rich_menu_id: 'richmenu-1' } }
  let(:bytes) { "\xFF\xD8\xFF".b }

  context 'with valid arguments' do
    before { stub_line_data(:get, 'v2/bot/richmenu/richmenu-1/content', body: bytes, content_type: 'image/jpeg') }

    it_behaves_like 'successful call', value: -> { { body: bytes, content_type: 'image/jpeg', content_length: bytes.bytesize } }
  end

  context 'with invalid arguments' do
    it_behaves_like 'failed call', message: 'rich_menu_id: required', rich_menu_id: ''
  end
end
