RSpec.describe 'LINE Messaging read-only APIs' do
  describe 'Bot::Show', vcr: { cassette_name: 'bot/show' } do
    it 'returns the official account profile' do
      result = LineMessaging::Bot::Show.new.call

      expect(result).to be_success_monad
      expect(result.value!).to include(
        basicId: '@682mgvlv',
        chatMode: be_a(String),
        markAsReadMode: be_a(String)
      )
      expect(LineMessaging.last_request_id).to be_present
    end
  end

  describe 'Messages::Quota::Show', vcr: { cassette_name: 'messages/quota_show' } do
    it 'returns the channel monthly message quota' do
      result = LineMessaging::Messages::Quota::Show.new.call

      expect(result).to be_success_monad
      expect(result.value!).to include(type: be_a(String))
    end
  end

  describe 'Messages::Quota::Consumption', vcr: { cassette_name: 'messages/quota_consumption' } do
    it 'returns total monthly message usage' do
      result = LineMessaging::Messages::Quota::Consumption.new.call

      expect(result).to be_success_monad
      expect(result.value!).to include(totalUsage: be_a(Integer))
    end
  end

  describe 'Webhooks::Endpoint::Show', vcr: { cassette_name: 'webhooks/endpoint_show' } do
    it 'returns the configured webhook endpoint status' do
      result = LineMessaging::Webhooks::Endpoint::Show.new.call

      expect(result).to be_success_monad
      expect(result.value!).to include(
        endpoint: a_string_starting_with('https://'),
        active: be(true).or(be(false))
      )
    end
  end

  describe 'RichMenus::Index', vcr: { cassette_name: 'rich_menus/index' } do
    it 'lists configured rich menus' do
      result = LineMessaging::RichMenus::Index.new.call

      expect(result).to be_success_monad
      expect(result.value!).to be_an(Array)
    end
  end

  describe 'RichMenus::Aliases::Index', vcr: { cassette_name: 'rich_menus/aliases_index' } do
    it 'lists configured rich menu aliases' do
      result = LineMessaging::RichMenus::Aliases::Index.new.call

      expect(result).to be_success_monad
      expect(result.value!).to be_an(Array)
    end
  end

  describe 'Messages::Validate', vcr: { cassette_name: 'messages/validate_flex' } do
    it 'validates a Flex card with actions and quick replies without sending' do
      flex = LineMessaging::UI::Flex
      actions = LineMessaging::UI::Actions
      card = flex.bubble(
        header: flex.box(layout: 'vertical', contents: [flex.text('ACTION REQUIRED', weight: 'bold', size: 'xs', color: '#B45309')]),
        body: flex.box(
          layout: 'vertical',
          spacing: 'sm',
          contents: [
            flex.text('Unit 302 — Request #42', weight: 'bold', size: 'lg', wrap: true),
            flex.text('Please confirm availability.', size: 'sm', color: '#4B5563', wrap: true)
          ]
        ),
        footer: flex.box(
          layout: 'vertical',
          spacing: 'sm',
          contents: [
            flex.button(style: 'primary', action: actions.postback(label: 'Confirm', data: 'req=42&choice=yes', display_text: 'Confirmed')),
            flex.button(style: 'secondary', action: actions.datetime_picker(label: 'Pick time', data: 'req=42&choice=time', mode: 'time'))
          ]
        )
      )
      quick_reply = LineMessaging::UI::QuickReply.build(
        actions.camera(label: 'Take photo'),
        actions.camera_roll(label: 'Choose photo')
      )
      message = LineMessaging::UI.flex(alt_text: 'Unit 302 request', contents: card, quick_reply:)

      result = LineMessaging::Messages::Validate.new.call(type: :push, messages: [message])

      expect(result).to be_success_monad
      expect(result.value!).to eq({})
    end
  end

  describe 'AccessTokens::Stateless::Create', vcr: { cassette_name: 'access_tokens/stateless_create' } do
    it 'mints a 15-minute stateless channel access token' do
      result = LineMessaging::AccessTokens::Stateless::Create.new.call

      expect(result).to be_success_monad
      expect(result.value!).to include(
        access_token: be_a(String).and(be_present),
        token_type: 'Bearer',
        expires_in: be_a(Integer)
      )
    end
  end
end
