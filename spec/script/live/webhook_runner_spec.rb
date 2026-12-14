require 'stringio'
require_relative '../../../script/live/output'
require_relative '../../../script/live/webhook_runner'

RSpec.describe Live::WebhookRunner do
  let(:buffer) { StringIO.new }
  let(:output) { Live::Output.new(io: buffer) }

  it 'sets, tests, and restores the previous webhook endpoint on shutdown' do
    stub_line(:get, 'v2/bot/channel/webhook/endpoint', body: { endpoint: 'https://old.example.com/webhook', active: true })
    stub_line(:put, 'v2/bot/channel/webhook/endpoint')
    stub_line(:post, 'v2/bot/channel/webhook/test', body: { success: true, statusCode: 200, reason: 'OK' })

    runner = described_class.new(output:, webhook_url: 'https://new.example.com/webhook')
    runner.configure_webhook_endpoint
    runner.shutdown!

    expect(a_line_request(:put, 'v2/bot/channel/webhook/endpoint', body: { endpoint: 'https://new.example.com/webhook' })).to have_been_made.once
    expect(a_line_request(:post, 'v2/bot/channel/webhook/test', body: { endpoint: 'https://new.example.com/webhook' })).to have_been_made.once
    expect(a_line_request(:put, 'v2/bot/channel/webhook/endpoint', body: { endpoint: 'https://old.example.com/webhook' })).to have_been_made.once
  end
end
