RSpec.describe LineMessaging::Messages::Quota::Show do
  let(:quota) { { type: 'limited', value: 200 } }

  before { stub_line(:get, 'v2/bot/message/quota', body: quota) }

  it_behaves_like 'successful call', value: -> { quota }
end
