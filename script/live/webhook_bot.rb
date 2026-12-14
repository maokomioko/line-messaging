require_relative 'payloads'
require_relative 'webhook_actions'

module Live
  class WebhookBot
    WEBHOOK_PATHS = %w[/ /webhook].freeze
    MEDIA_TYPES = %w[image video audio file].freeze
    ACTION_COMMANDS = {
      'profile' => :profile_text, 'quota' => :quota_text, 'push' => :push_test_text, 'read' => :mark_read_text,
      'link' => :link_token_text, 'richmenu' => :attach_rich_menu_text, 'richmenu clean' => :clean_rich_menu_text, 'group' => :inspect_group_text
    }.freeze

    def initialize(output:, async: true, media_dir: 'tmp/live_media')
      @output = output
      @async = async
      @actions = WebhookActions.new(output:, media_dir:)
      @seen_ids = Set.new
      @mutex = Mutex.new
    end

    def handle_http(method:, path:, headers:, body:)
      return [200, 'application/json', '{"ok":true}'] if method == 'GET' && path == '/health'
      return [404, 'application/json', '{"error":"not found"}'] unless method == 'POST' && WEBHOOK_PATHS.include?(path)

      process_webhook(headers:, body:)
    end

    def cleanup!
      @actions.cleanup!
    end

    private

    def process_webhook(headers:, body:)
      parsed = LineMessaging::Webhooks::Parse.new.call(headers:, body:)
      unless parsed.success?
        @output.fail('Webhooks::Parse', parsed.failure)
        return [401, 'application/json', '{"error":"invalid signature"}']
      end

      payload = parsed.value!
      events = payload[:events]
      if events.empty?
        @output.pass('Webhook verify ping', "destination=#{payload[:destination]} events=0")
      else
        @output.info "\n<- Webhook destination=#{payload[:destination]} events=#{events.size}"
        events.each { |event| @async ? Thread.new(event) { |item| safe_handle_event(item) } : safe_handle_event(event) }
      end

      [200, 'application/json', '{"ok":true}']
    end

    def safe_handle_event(event)
      log_event(event)
      route_event(event)
    rescue StandardError => e
      @output.fail("Event #{event[:type]}", "#{e.class}: #{e.message}")
    end

    def log_event(event)
      src = event[:source] || {}
      id = event[:webhookEventId]
      redelivery = event.dig(:deliveryContext, :isRedelivery) == true || (id && @mutex.synchronize { !@seen_ids.add?(id) })
      tags = ["type=#{event[:type]}", src[:userId] && "LINE_TEST_USER_ID=#{src[:userId]}", src[:groupId] && "LINE_TEST_GROUP_ID=#{src[:groupId]}", id && "event_id=#{id}"]
      @output.info "   #{(tags.compact + (redelivery ? ['REDELIVERY'] : [])).join(' | ')}"
    end

    def route_event(event)
      case event[:type]
      when 'message' then handle_message(event)
      when 'postback' then handle_postback(event)
      when 'follow' then reply(event[:replyToken], 'Followed! Send "help" to see live test commands.')
      when 'join' then reply(event[:replyToken], 'Joined group! Send "group" to inspect group APIs.')
      end
    end

    def handle_message(event)
      type = event.dig(:message, :type)
      return dispatch_command(event) if type == 'text'

      reply(event[:replyToken], MEDIA_TYPES.include?(type) ? @actions.download_text(event) : "Received #{type} message (id=#{event.dig(:message, :id)}).")
    end

    def dispatch_command(event)
      return if event[:replyToken].blank?

      cmd = event.dig(:message, :text).to_s.strip.downcase
      payload = case cmd
                when 'help' then Payloads::HELP_TEXT
                when 'flex' then send_flex(event)
                when 'carousel' then [Payloads.flex_carousel]
                else ACTION_COMMANDS[cmd] ? @actions.public_send(ACTION_COMMANDS[cmd], event) : echo_message(event)
                end
      reply(event[:replyToken], payload)
    end

    def send_flex(event)
      id = event.dig(:source, :userId)
      @output.check('Chats::Loading::Start', LineMessaging::Chats::Loading::Start.new.call(chat_id: id, loading_seconds: 5)) if event.dig(:source, :type) == 'user' && id.present?

      [Payloads.flex_card]
    end

    def handle_postback(event)
      data, params = event[:postback]&.values_at(:data, :params)
      reply(event[:replyToken], params ? "Postback received: data=#{data} params=#{params.inspect}" : "Postback received: data=#{data}")
    end

    def echo_message(event)
      src = event[:source] || {}
      text = "Echo: #{event.dig(:message, :text)}\nuserId=#{src[:userId] || 'n/a'} groupId=#{src[:groupId] || 'n/a'}\nSend 'help' for commands."
      [LineMessaging::UI.text(text, quote_token: event.dig(:message, :quoteToken))]
    end

    def reply(reply_token, messages)
      return if reply_token.blank?

      @output.check('Messages::Reply', LineMessaging::Messages::Reply.new.call(reply_token:, messages: messages.is_a?(String) ? [LineMessaging::UI.text(messages)] : messages))
    end
  end
end
