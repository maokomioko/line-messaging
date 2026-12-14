RSpec.describe LineMessaging::Messages::Content::Preview::Show do
  let(:args) { { message_id: '325708' } }
  let(:bytes) { "\xFF\xD8\xFF\xE0".b }

  context 'with valid arguments' do
    before { stub_line_data(:get, 'v2/bot/message/325708/content/preview', body: bytes, content_type: 'image/jpeg') }

    it_behaves_like 'successful call', value: { body: "\xFF\xD8\xFF\xE0".b, content_type: 'image/jpeg', content_length: 4 }
  end

  context 'with invalid arguments' do
    it_behaves_like 'failed call', message: 'message_id: required', message_id: ''
  end
end
