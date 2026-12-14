require 'stringio'
require_relative '../../../script/live/output'
require_relative '../../../script/live/read_suite'

RSpec.describe Live::ReadSuite do
  let(:buffer) { StringIO.new }
  let(:output) { Live::Output.new(io: buffer) }

  before do
    stub_line(:post, 'oauth2/v3/token', body: { access_token: 'stateless-tok-1234', token_type: 'Bearer', expires_in: 900 })
    stub_line(:get, 'v2/bot/info', body: { displayName: 'Test Bot', basicId: '@test', chatMode: 'bot', markAsReadMode: 'auto' })
    stub_line(:get, 'v2/bot/message/quota', body: { type: 'limited', value: 200 })
    stub_line(:get, 'v2/bot/message/quota/consumption', body: { totalUsage: 5 })
    stub_line(:get, 'v2/bot/channel/webhook/endpoint', body: { endpoint: 'https://example.com/webhook', active: true })
    stub_line(:get, 'v2/bot/richmenu/list', body: { richmenus: [] })
    stub_line(:get, 'v2/bot/user/all/richmenu', status: 404, body: { message: 'Not found' })
    stub_line(:get, 'v2/bot/richmenu/alias/list', body: { aliases: [] })
    stub_line(:post, 'v2/bot/message/validate/push')
    stub_line(:post, 'v2/bot/message/validate/reply')
    stub_line(:post, 'v2/bot/richmenu/validate')
    stub_line(:get, 'v2/bot/profile/U123', body: { userId: 'U123', displayName: 'Alice' })
    stub_line(:get, 'v2/bot/user/U123/richmenu', status: 404, body: { message: 'Not found' })
    stub_line(:get, 'v2/bot/group/C999/summary', body: { groupId: 'C999', groupName: 'QA Group' })
    stub_line(:get, 'v2/bot/group/C999/members/count', body: { count: 3 })
    stub_line(:get, 'v2/bot/group/C999/members/ids', status: 403, body: { message: 'Access denied' })
    stub_line(:get, 'v2/bot/group/C999/member/U123', body: { userId: 'U123', displayName: 'Alice' })
  end

  it 'passes all read-only checks and handles 404 default menu and 403 group member ids' do
    described_class.new(output:, user_id: 'U123', group_id: 'C999').run

    expect(output.ok?).to be(true)
    expect(output.failed).to eq(0)
    expect(output.skipped).to eq(1)
    expect(buffer.string).to include('AccessTokens::Upsert (cache hit)')
    expect(buffer.string).to include('none configured (HTTP 404)')
    expect(buffer.string).to include('requires verified/premium Official Account')
  end
end
