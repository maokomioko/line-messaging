RSpec.describe LineMessaging::Messages::Content::Show do
  let(:args) { { message_id: '325708' } }
  let(:bytes) { "\x89PNG\r\n\x1A\n".b }

  context 'with valid arguments' do
    before { stub_line_data(:get, 'v2/bot/message/325708/content', body: bytes, content_type: 'image/png') }

    it_behaves_like 'successful call', value: -> { { body: bytes, content_type: 'image/png', content_length: bytes.bytesize } }
  end

  context 'with invalid arguments' do
    it_behaves_like 'failed call', message: 'message_id: required', message_id: ''
  end
end
