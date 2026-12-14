require_relative 'http_server'
require_relative 'webhook_bot'

module Live
  class WebhookRunner
    def initialize(output:, host: '127.0.0.1', port: 4567, webhook_url: nil)
      @output = output
      @host = host
      @port = port
      @webhook_url = webhook_url.presence
      @previous_endpoint = nil
      @endpoint_updated = false
    end

    def run
      @bot = WebhookBot.new(output: @output)
      @server = HttpServer.new(host: @host, port: @port) { |**req| @bot.handle_http(**req) }
      @server.start
      print_banner
      configure_webhook_endpoint if @webhook_url
      wait_for_shutdown
    ensure
      shutdown!
    end

    def configure_webhook_endpoint
      current = LineMessaging::Webhooks::Endpoint::Show.new.call
      @previous_endpoint = current.value![:endpoint] if current.success?

      updated = @output.check('Webhooks::Endpoint::Update', LineMessaging::Webhooks::Endpoint::Update.new.call(endpoint: @webhook_url)) do
        @webhook_url
      end
      return unless updated.success?

      @endpoint_updated = true
      @output.check('Webhooks::Endpoint::Test', LineMessaging::Webhooks::Endpoint::Test.new.call(endpoint: @webhook_url)) do |body|
        "success=#{body[:success]} status=#{body[:statusCode]} reason=#{body[:reason]}"
      end
    end

    def shutdown!
      @bot&.cleanup!
      restore_webhook_endpoint if @endpoint_updated
      @server&.stop
    end

    private

    def print_banner
      @output.section('LINE Live Webhook Server')
      @output.info "Listening on http://#{@host}:#{@server.port} (POST / or /webhook, GET /health)"
      @output.info "Expose with ngrok:     ngrok http #{@server.port}"
      @output.info "Expose with Tailscale: tailscale funnel #{@server.port}"
      @output.info 'Press Ctrl+C to stop (restores previous webhook URL and cleans up test rich menus).'
    end

    def wait_for_shutdown
      read_io, write_io = IO.pipe
      previous = %w[INT TERM].to_h { |signal| [signal, trap_signal(signal, write_io)] }
      read_io.read(1)
    ensure
      previous&.each { |signal, handler| Signal.trap(signal, handler) if handler }
      read_io&.close
      write_io&.close
    end

    def trap_signal(signal, write_io)
      Signal.trap(signal) do
        write_io.write_nonblock('x')
      rescue IOError, Errno::EAGAIN
        nil
      end
    end

    def restore_webhook_endpoint
      @endpoint_updated = false
      return if @previous_endpoint.blank? || @previous_endpoint == @webhook_url

      @output.check('Webhooks::Endpoint::Update (restore)', LineMessaging::Webhooks::Endpoint::Update.new.call(endpoint: @previous_endpoint)) do
        @previous_endpoint
      end
    end
  end
end
