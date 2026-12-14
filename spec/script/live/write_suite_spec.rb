require 'stringio'
require_relative '../../../script/live/output'
require_relative '../../../script/live/write_suite'

RSpec.describe Live::WriteSuite do
  let(:buffer) { StringIO.new }
  let(:output) { Live::Output.new(io: buffer) }
  let(:png) { Live::Payloads.rich_menu_png }

  def stub_base_write_endpoints
    stub_line(:get, 'v2/bot/profile/U123', body: { userId: 'U123', displayName: 'Alice' })
    stub_line(:post, 'v2/bot/user/U123/linkToken', body: { linkToken: 'link-token-1234567890' })
    stub_line(:post, 'v2/bot/chat/loading/start')
    stub_request(:post, line_pattern('v2/bot/message/push')).to_return(
      { status: 200, body: { sentMessages: [{ id: '1' }] }.to_json, headers: LineMessagingStubs::JSON_HEADERS },
      { status: 409, body: { message: 'The request has already been accepted' }.to_json, headers: LineMessagingStubs::JSON_HEADERS }
    )
    stub_line(:post, 'v2/bot/message/multicast')
  end

  def stub_rich_menu_endpoints(link_status: 200)
    stub_line(:post, 'v2/bot/richmenu/validate')
    stub_line(:post, 'v2/bot/richmenu', body: { richMenuId: 'richmenu-1' })
    stub_line(:get, 'v2/bot/richmenu/richmenu-1', body: { richMenuId: 'richmenu-1', name: 'line-messaging-client live test' })
    stub_line_data(:post, 'v2/bot/richmenu/richmenu-1/content', body: '{}', content_type: 'application/json')
    stub_line_data(:get, 'v2/bot/richmenu/richmenu-1/content', body: png, content_type: 'image/png')
    stub_line(:post, 'v2/bot/richmenu/alias')
    alias_url = %r{\Ahttps://api\.line\.me/v2/bot/richmenu/alias/live-test-\d+\z}
    stub_line(:get, alias_url, body: { richMenuId: 'richmenu-1' })
    stub_line(:post, alias_url)
    stub_line(:delete, alias_url)
    stub_line(:post, 'v2/bot/richmenu/bulk/link')
    stub_line(:post, 'v2/bot/richmenu/bulk/unlink')
    stub_line(:post, 'v2/bot/user/U123/richmenu/richmenu-1', status: link_status)
    stub_line(:get, 'v2/bot/user/U123/richmenu', body: { richMenuId: 'richmenu-1' })
    stub_line(:delete, 'v2/bot/user/U123/richmenu')
    stub_line(:delete, 'v2/bot/richmenu/richmenu-1')
  end

  it 'verifies push retry_key 409 and completes rich menu lifecycle with cleanup' do
    stub_base_write_endpoints
    stub_rich_menu_endpoints

    described_class.new(output:, user_id: 'U123').run

    expect(output.ok?).to be(true)
    expect(buffer.string).to include('duplicate_retry_key?=true')
    expect(a_line_request(:delete, 'v2/bot/user/U123/richmenu')).to have_been_made.once
    expect(a_line_request(:delete, 'v2/bot/richmenu/richmenu-1')).to have_been_made.once
  end

  it 'still deletes alias and rich menu when linking fails' do
    stub_base_write_endpoints
    stub_rich_menu_endpoints(link_status: 400)

    described_class.new(output:, user_id: 'U123').run

    expect(output.ok?).to be(false)
    expect(a_line_request(:delete, %r{v2/bot/richmenu/alias/live-test-\d+})).to have_been_made.once
    expect(a_line_request(:delete, 'v2/bot/richmenu/richmenu-1')).to have_been_made.once
    expect(a_line_request(:delete, 'v2/bot/user/U123/richmenu')).not_to have_been_made
  end
end
