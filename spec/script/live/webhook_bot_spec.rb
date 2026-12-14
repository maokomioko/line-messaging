require 'stringio'
require 'tmpdir'
require_relative '../../../script/live/output'
require_relative '../../../script/live/webhook_bot'

RSpec.describe Live::WebhookBot do
  let(:buffer) { StringIO.new }
  let(:output) { Live::Output.new(io: buffer) }
  let(:media_dir) { Dir.mktmpdir('line-live-media') }
  let(:bot) { described_class.new(output:, async: false, media_dir:) }

  after { FileUtils.rm_rf(media_dir) }

  def post_webhook(*events)
    body = { destination: 'Ubot', events: }.to_json
    headers = { 'x-line-signature' => LineMessaging::Webhooks.signature(body:, secret: LINE_TEST_CHANNEL_SECRET) }
    bot.handle_http(method: 'POST', path: '/webhook', headers:, body:)
  end

  it 'responds 200 to GET /health' do
    status, _, body = bot.handle_http(method: 'GET', path: '/health', headers: {}, body: '')

    expect(status).to eq(200)
    expect(body).to eq('{"ok":true}')
  end

  it 'rejects invalid webhook signatures with 401' do
    status, = bot.handle_http(method: 'POST', path: '/webhook', headers: { 'x-line-signature' => 'bad' }, body: '{}')

    expect(status).to eq(401)
  end

  it 'accepts empty webhook verification pings' do
    status, = post_webhook

    expect(status).to eq(200)
    expect(buffer.string).to include('Webhook verify ping')
  end

  it 'handles flex command by starting loading indicator and replying with Flex card' do
    stub_line(:post, 'v2/bot/chat/loading/start')
    stub_line(:post, 'v2/bot/message/reply')

    status, = post_webhook(
      type: 'message',
      webhookEventId: 'evt-1',
      replyToken: 'reply-1',
      source: { type: 'user', userId: 'U123' },
      message: { id: 'm1', type: 'text', text: 'flex' }
    )

    expect(status).to eq(200)
    expect(a_line_request(:post, 'v2/bot/chat/loading/start')).to have_been_made.once
    expect(a_line_request(:post, 'v2/bot/message/reply')).to have_been_made.once
  end

  it 'handles read command using message markAsReadToken' do
    stub_line(:post, 'v2/bot/chat/markAsRead')
    stub_line(:post, 'v2/bot/message/reply')

    post_webhook(
      type: 'message',
      replyToken: 'reply-2',
      source: { type: 'user', userId: 'U123' },
      message: { id: 'm2', type: 'text', text: 'read', markAsReadToken: 'read-tok-1' }
    )

    expect(a_line_request(:post, 'v2/bot/chat/markAsRead', body: { markAsReadToken: 'read-tok-1' })).to have_been_made.once
  end

  it 'downloads binary media messages to disk and replies with metadata' do
    stub_line_data(:get, 'v2/bot/message/m-img/content', body: "\xFF\xD8\xFF".b, content_type: 'image/jpeg')
    stub_line_data(:get, 'v2/bot/message/m-img/content/preview', body: "\xFF\xD8".b, content_type: 'image/jpeg')
    stub_line(:post, 'v2/bot/message/reply')

    post_webhook(
      type: 'message',
      replyToken: 'reply-3',
      source: { type: 'user', userId: 'U123' },
      message: { id: 'm-img', type: 'image' }
    )

    saved = File.join(media_dir, 'm-img.jpg')
    expect(File.binread(saved)).to eq("\xFF\xD8\xFF".b)
    expect(a_line_data_request(:get, 'v2/bot/message/m-img/content/preview')).to have_been_made.once
    expect(a_line_request(:post, 'v2/bot/message/reply')).to have_been_made.once
  end

  it 'replies to postback events with parsed data and params' do
    stub_line(:post, 'v2/bot/message/reply')

    post_webhook(
      type: 'postback',
      replyToken: 'reply-4',
      source: { type: 'user', userId: 'U123' },
      postback: { data: 'live=time', params: { time: '12:30' } }
    )

    expect(
      a_line_request(
        :post,
        'v2/bot/message/reply',
        body: {
          replyToken: 'reply-4',
          messages: [{ type: 'text', text: 'Postback received: data=live=time params={time: "12:30"}' }],
          notificationDisabled: false
        }
      )
    ).to have_been_made.once
  end
end
