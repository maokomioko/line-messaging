RSpec.describe LineMessaging::Messages::Content::Transcoding::Show do
  let(:args) { { message_id: '325708' } }

  context 'with valid arguments' do
    before { stub_line_data(:get, 'v2/bot/message/325708/content/transcoding', body: { status: 'succeeded' }.to_json, content_type: 'application/json') }

    it_behaves_like 'successful call', value: { status: 'succeeded' }
  end

  context 'with invalid arguments' do
    it_behaves_like 'failed call', message: 'message_id: required', message_id: ''
  end
end
