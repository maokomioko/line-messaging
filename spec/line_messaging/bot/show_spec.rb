RSpec.describe LineMessaging::Bot::Show do
  let(:info) { { userId: 'Ubot123', basicId: '@682mgvlv', displayName: 'Example Bot' } }

  before { stub_line(:get, 'v2/bot/info', body: info) }

  it_behaves_like 'successful call', value: -> { info }
end
