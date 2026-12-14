RSpec.describe LineMessaging::RichMenus::Image::Upload do
  let(:args) { { rich_menu_id: 'richmenu-1', content:, content_type: 'image/png' } }
  let(:content) { "\x89PNG\r\n\x1A\n".b }

  context 'with valid arguments' do
    it 'uploads raw bytes to api-data.line.me with Content-Type' do
      stub_line_data(:post, 'v2/bot/richmenu/richmenu-1/content', body: '{}', content_type: 'application/json')

      expect(result).to be_success_monad
      expect(result.value!).to be(true)
      expect(a_line_data_request(:post, 'v2/bot/richmenu/richmenu-1/content', body: content, headers: { 'Content-Type' => 'image/png' })).to have_been_made.once
    end
  end

  context 'with invalid arguments' do
    it_behaves_like 'failed call', message: 'content_type: unsupported_media_type', content_type: 'image/webp'
    it_behaves_like 'failed call', message: 'content: required', content: ''
  end
end
