RSpec.describe LineMessaging::Messages::Quota::Consumption do
  let(:consumption) { { totalUsage: 12 } }

  before { stub_line(:get, 'v2/bot/message/quota/consumption', body: consumption) }

  it_behaves_like 'successful call', value: -> { consumption }
end
