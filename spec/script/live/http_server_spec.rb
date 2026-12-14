require 'socket'
require_relative '../../../script/live/http_server'

RSpec.describe Live::HttpServer do
  let(:received) { [] }
  let(:server) do
    described_class.new(host: '127.0.0.1', port: 0) do |**request|
      received << request
      [200, 'application/json', '{"ok":true}']
    end
  end

  before { server.start }

  after { server.stop }

  def send_raw(raw_http)
    TCPSocket.open('127.0.0.1', server.port) do |socket|
      socket.write(raw_http)
      socket.read
    end
  end

  it 'preserves exact UTF-8 request bytes for HMAC verification' do
    body = '{"destination":"U1","events":[{"message":{"text":"こんにちは 🎉"}}]}'.b
    signature = LineMessaging::Webhooks.signature(body:, secret: LINE_TEST_CHANNEL_SECRET)
    raw = "POST /webhook HTTP/1.1\r\n" \
          "Host: localhost\r\n" \
          "X-Line-Signature: #{signature}\r\n" \
          "Content-Length: #{body.bytesize}\r\n\r\n" \
          "#{body}"

    response = send_raw(raw)

    expect(response).to start_with("HTTP/1.1 200 OK\r\n")
    expect(received.first[:path]).to eq('/webhook')
    parsed = LineMessaging::Webhooks::Parse.new.call(headers: received.first[:headers], body: received.first[:body])
    expect(parsed).to be_success_monad
    expect(parsed.value![:events].first.dig(:message, :text)).to eq('こんにちは 🎉')
  end

  it 'decodes Transfer-Encoding: chunked request bodies' do
    part1 = '{"events":'
    part2 = '[]}'
    raw = "POST /webhook HTTP/1.1\r\n" \
          "Host: localhost\r\n" \
          "Transfer-Encoding: chunked\r\n\r\n" \
          "#{part1.bytesize.to_s(16)}\r\n#{part1}\r\n" \
          "#{part2.bytesize.to_s(16)}\r\n#{part2}\r\n" \
          "0\r\n\r\n"

    response = send_raw(raw)

    expect(response).to start_with("HTTP/1.1 200 OK\r\n")
    expect(received.first[:body]).to eq('{"events":[]}')
  end

  it 'returns 413 when Content-Length exceeds MAX_BODY_BYTES' do
    raw = "POST /webhook HTTP/1.1\r\n" \
          "Host: localhost\r\n" \
          "Content-Length: #{described_class::MAX_BODY_BYTES + 1}\r\n\r\n"

    response = send_raw(raw)

    expect(response).to start_with("HTTP/1.1 413 Payload Too Large\r\n")
    expect(received).to be_empty
  end
end
