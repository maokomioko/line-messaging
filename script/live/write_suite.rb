require 'securerandom'
require_relative 'payloads'
require_relative 'rich_menu_lifecycle'

module Live
  class WriteSuite
    def initialize(output:, user_id:, pause: false, skip_richmenu: false, input: $stdin)
      @output = output
      @user_id = user_id.to_s.strip
      @pause = pause
      @skip_richmenu = skip_richmenu
      @input = input
    end

    def run
      raise LineMessaging::ArgumentError, 'Pass --to <userId> or set LINE_TEST_USER_ID' if @user_id.empty?

      @output.section("User & chat APIs (#{@user_id})")
      check_user_and_chat

      @output.section('Outbound messaging (consumes push quota)')
      check_push_and_retry_key
      check_multicast

      unless @skip_richmenu
        @output.section('RichMenu lifecycle (auto-cleaned)')
        RichMenuLifecycle.new(output: @output).run(user_id: @user_id, pause: @pause, input: @input)
      end
      @output.summary
      @output
    end

    private

    def check_user_and_chat
      @output.check('Users::Profile::Show', LineMessaging::Users::Profile::Show.new.call(user_id: @user_id)) do |profile|
        "displayName=#{profile[:displayName]}"
      end
      @output.check('Users::LinkToken::Create', LineMessaging::Users::LinkToken::Create.new.call(user_id: @user_id)) do |body|
        "linkToken=#{@output.mask(body[:linkToken])}"
      end
      @output.check('Chats::Loading::Start', LineMessaging::Chats::Loading::Start.new.call(chat_id: @user_id, loading_seconds: 10)) do
        'loadingSeconds=10'
      end
    end

    def check_push_and_retry_key
      retry_key = SecureRandom.uuid
      messages = [
        LineMessaging::UI.text("Live Push test (#{Time.now.utc.strftime('%H:%M:%S UTC')})"),
        Payloads.flex_card
      ]

      first = LineMessaging::Messages::Push.new.call(to: @user_id, messages:, retry_key:)
      return unless @output.check('Messages::Push (with retry_key)', first) { "retry_key=#{retry_key}" }.success?

      duplicate = LineMessaging::Messages::Push.new.call(to: @user_id, messages:, retry_key:)
      verify_duplicate_retry_key(duplicate)
    end

    def verify_duplicate_retry_key(result)
      if result.failure? && result.failure.is_a?(LineMessaging::ApiError) && result.failure.duplicate_retry_key?
        @output.pass('Messages::Push (duplicate retry_key -> 409)', 'duplicate_retry_key?=true')
      else
        @output.fail('Messages::Push (duplicate retry_key -> 409)', result.failure || 'expected HTTP 409 Conflict')
      end
    end

    def check_multicast
      retry_key = SecureRandom.uuid
      messages = [LineMessaging::UI.text('Live Multicast test (1 recipient)')]

      @output.check(
        'Messages::Multicast',
        LineMessaging::Messages::Multicast.new.call(to: [@user_id], messages:, retry_key:)
      ) { "retry_key=#{retry_key}" }
    end
  end
end
