require_relative 'payloads'

module Live
  class RichMenuLifecycle
    attr_reader :rich_menu_id, :linked_user_id

    def initialize(output:)
      @output = output
      @rich_menu_id = nil
      @alias_id = nil
      @linked_user_id = nil
    end

    def run(user_id:, pause: false, input: $stdin)
      create_and_link(user_id:)
      if pause && @linked_user_id
        @output.info "\nRich menu #{@rich_menu_id} is linked to #{user_id}. Check LINE, then press Enter to clean up..."
        input.gets
      end
    ensure
      cleanup!
    end

    def create_and_link(user_id:)
      return unless create_menu?
      return unless upload_and_verify_image?

      verify_alias
      verify_bulk_link(user_id)
      link_user(user_id)
    end

    def cleanup!
      if @linked_user_id
        user_id = @linked_user_id
        @linked_user_id = nil
        @output.check('RichMenus::Users::Unlink (cleanup)', LineMessaging::RichMenus::Users::Unlink.new.call(user_id:))
      end

      if @alias_id
        alias_id = @alias_id
        @alias_id = nil
        @output.check('RichMenus::Aliases::Delete (cleanup)', LineMessaging::RichMenus::Aliases::Delete.new.call(rich_menu_alias_id: alias_id))
      end

      return unless @rich_menu_id

      menu_id = @rich_menu_id
      @rich_menu_id = nil
      @output.check('RichMenus::Delete (cleanup)', LineMessaging::RichMenus::Delete.new.call(rich_menu_id: menu_id))
    end

    private

    def create_menu?
      attributes = Payloads.rich_menu_attributes
      return false unless @output.check('RichMenus::Validate', LineMessaging::RichMenus::Validate.new.call(attributes:)).success?

      created = @output.check('RichMenus::Create', LineMessaging::RichMenus::Create.new.call(attributes:)) { |b| "richMenuId=#{b[:richMenuId]}" }
      return false unless created.success?

      @rich_menu_id = created.value![:richMenuId]
      @output.check('RichMenus::Show', LineMessaging::RichMenus::Show.new.call(rich_menu_id: @rich_menu_id)) { |b| "name=#{b[:name]}" }.success?
    end

    def upload_and_verify_image?
      png = Payloads.rich_menu_png
      upload = LineMessaging::RichMenus::Image::Upload.new.call(rich_menu_id: @rich_menu_id, content: png, content_type: 'image/png')
      return false unless @output.check('RichMenus::Image::Upload', upload) { "#{png.bytesize} bytes" }.success?

      verify_downloaded_png?(LineMessaging::RichMenus::Image::Show.new.call(rich_menu_id: @rich_menu_id))
    end

    def verify_downloaded_png?(result)
      unless result.success?
        @output.fail('RichMenus::Image::Show', result.failure)
        return false
      end

      body = result.value![:body]
      if body.to_s.b.start_with?(Payloads::PNG_SIGNATURE)
        @output.pass('RichMenus::Image::Show', "#{body.bytesize} bytes content_type=#{result.value![:content_type]}")
        true
      else
        @output.fail('RichMenus::Image::Show', 'downloaded bytes did not start with PNG signature')
        false
      end
    end

    def verify_alias
      candidate = "live-test-#{Time.now.to_i}"
      created = LineMessaging::RichMenus::Aliases::Create.new.call(rich_menu_alias_id: candidate, rich_menu_id: @rich_menu_id)
      return unless @output.check('RichMenus::Aliases::Create', created) { "alias=#{candidate}" }.success?

      @alias_id = candidate
      @output.check('RichMenus::Aliases::Show', LineMessaging::RichMenus::Aliases::Show.new.call(rich_menu_alias_id: @alias_id)) { |body| "richMenuId=#{body[:richMenuId]}" }
      @output.check('RichMenus::Aliases::Update', LineMessaging::RichMenus::Aliases::Update.new.call(rich_menu_alias_id: @alias_id, rich_menu_id: @rich_menu_id))
    end

    def verify_bulk_link(user_id)
      linked = @output.check('RichMenus::Users::BulkLink', LineMessaging::RichMenus::Users::BulkLink.new.call(rich_menu_id: @rich_menu_id, user_ids: [user_id]))
      return unless linked.success?

      @linked_user_id = user_id
      unlinked = @output.check('RichMenus::Users::BulkUnlink', LineMessaging::RichMenus::Users::BulkUnlink.new.call(user_ids: [user_id]))
      @linked_user_id = nil if unlinked.success?
    end

    def link_user(user_id)
      linked = LineMessaging::RichMenus::Users::Link.new.call(user_id:, rich_menu_id: @rich_menu_id)
      return unless @output.check('RichMenus::Users::Link', linked).success?

      @linked_user_id = user_id
      @output.check('RichMenus::Users::Show', LineMessaging::RichMenus::Users::Show.new.call(user_id:)) { |body| "richMenuId=#{body[:richMenuId]}" }
    end
  end
end
