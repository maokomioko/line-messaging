require_relative 'payloads'

module Live
  class ReadSuite
    def initialize(output:, user_id: nil, group_id: nil)
      @output = output
      @user_id = user_id.presence
      @group_id = group_id.presence
    end

    def run
      @output.section('Authentication')
      check_stateless_auth
      @output.section('Channel read-only APIs')
      check_bot_and_quota
      check_webhook_and_menus
      @output.section('Payload validation (zero quota)')
      check_validations
      check_user_apis if @user_id
      check_group_apis if @group_id
      @output.summary
      @output
    end

    private

    def check_stateless_auth
      config = LineMessaging.config
      return @output.skip('AccessTokens::Stateless::Create', 'set LINE_CHANNEL_ID + LINE_CHANNEL_SECRET') if config.channel_id.blank? || config.channel_secret.blank?

      @output.check('AccessTokens::Stateless::Create', LineMessaging::AccessTokens::Stateless::Create.new.call) do |body|
        "token=#{@output.mask(body[:access_token])} expires_in=#{body[:expires_in]}s"
      end
      check_stateless_upsert
    end

    def check_stateless_upsert
      LineMessaging.with_config(channel_access_token: nil, token_store: LineMessaging::MemoryTokenStore.new) do
        first = @output.check('AccessTokens::Upsert (mint)', LineMessaging::AccessTokens::Upsert.new.call) { |tok| "token=#{@output.mask(tok.access_token)}" }
        return unless first.success?

        second = LineMessaging::AccessTokens::Upsert.new.call
        check_cached_token(first.value!, second)
      end
    end

    def check_cached_token(first_token, second_result)
      if second_result.success? && second_result.value!.access_token == first_token.access_token
        @output.pass('AccessTokens::Upsert (cache hit)', 'reused cached stateless token')
      else
        @output.fail('AccessTokens::Upsert (cache hit)', second_result.failure || 'expected cached token reuse')
      end
    end

    def check_bot_and_quota
      @output.check('Bot::Show', LineMessaging::Bot::Show.new.call) do |bot|
        "#{bot[:displayName]} (#{bot[:basicId]}) chatMode=#{bot[:chatMode]} markAsReadMode=#{bot[:markAsReadMode]}"
      end
      @output.check('Messages::Quota::Show', LineMessaging::Messages::Quota::Show.new.call) { |q| "type=#{q[:type]} value=#{q[:value] || 'none'}" }
      @output.check('Messages::Quota::Consumption', LineMessaging::Messages::Quota::Consumption.new.call) { |u| "totalUsage=#{u[:totalUsage]}" }
    end

    def check_webhook_and_menus
      @output.check('Webhooks::Endpoint::Show', LineMessaging::Webhooks::Endpoint::Show.new.call) { |h| "endpoint=#{h[:endpoint]} active=#{h[:active]}" }
      @output.check('RichMenus::Index', LineMessaging::RichMenus::Index.new.call) { |menus| "count=#{menus.size}" }
      check_optional_not_found('RichMenus::Default::Show', LineMessaging::RichMenus::Default::Show.new.call) { |m| "richMenuId=#{m[:richMenuId]}" }
      @output.check('RichMenus::Aliases::Index', LineMessaging::RichMenus::Aliases::Index.new.call) { |list| "count=#{list.size}" }
    end

    def check_validations
      card = Payloads.flex_card
      @output.check('Messages::Validate (push flex)', LineMessaging::Messages::Validate.new.call(type: :push, messages: [card]))
      @output.check('Messages::Validate (reply flex)', LineMessaging::Messages::Validate.new.call(type: :reply, messages: [card]))
      @output.check('RichMenus::Validate', LineMessaging::RichMenus::Validate.new.call(attributes: Payloads.rich_menu_attributes))
    end

    def check_user_apis
      @output.section("User read-only APIs (#{@user_id})")
      @output.check('Users::Profile::Show', LineMessaging::Users::Profile::Show.new.call(user_id: @user_id)) { |p| "displayName=#{p[:displayName]}" }
      check_optional_not_found('RichMenus::Users::Show', LineMessaging::RichMenus::Users::Show.new.call(user_id: @user_id)) { |m| "richMenuId=#{m[:richMenuId]}" }
    end

    def check_group_apis
      @output.section("Group read-only APIs (#{@group_id})")
      @output.check('Groups::Summary::Show', LineMessaging::Groups::Summary::Show.new.call(group_id: @group_id)) { |s| "groupName=#{s[:groupName]}" }
      @output.check('Groups::Members::Count::Show', LineMessaging::Groups::Members::Count::Show.new.call(group_id: @group_id)) { |c| "count=#{c[:count]}" }
      check_group_members_ids
      return unless @user_id

      @output.check('Groups::Members::Profile::Show', LineMessaging::Groups::Members::Profile::Show.new.call(group_id: @group_id, user_id: @user_id)) do |profile|
        "displayName=#{profile[:displayName]}"
      end
    end

    def check_group_members_ids
      result = LineMessaging::Groups::Members::Ids::Index.new.call(group_id: @group_id)
      return @output.skip('Groups::Members::Ids::Index', 'HTTP 403 (requires verified/premium Official Account)') if http_status?(result, 403)

      @output.check('Groups::Members::Ids::Index', result) { |body| "memberIds=#{Array(body[:memberIds]).size}" }
    end

    def check_optional_not_found(label, result, &)
      return @output.pass(label, 'none configured (HTTP 404)') if http_status?(result, 404)

      @output.check(label, result, &)
    end

    def http_status?(result, code)
      result.failure? && result.failure.is_a?(LineMessaging::ApiError) && result.failure.status == code
    end
  end
end
