require 'fileutils'
require 'securerandom'
require_relative 'rich_menu_lifecycle'

module Live
  class WebhookActions
    LM = LineMessaging
    private_constant :LM
    CONTENT_EXTENSIONS = %w[image/jpeg jpg image/png png image/gif gif video/mp4 mp4 audio/m4a m4a audio/mpeg mp3 application/pdf pdf].each_slice(2).to_h.freeze

    def initialize(output:, media_dir: 'tmp/live_media')
      @output = output
      @media_dir = media_dir
      @active_rich_menu = nil
      @rich_menu_mutex = Mutex.new
    end

    def profile_text(event)
      with_user(event) do |user_id|
        checked(LM::Users::Profile::Show, user_id:) { |p| "Profile: #{p[:displayName]}\nuserId: #{p[:userId]}\nstatus: #{p[:statusMessage] || '(none)'}" }
      end
    end

    def quota_text(_event = nil)
      quota = @output.check('Messages::Quota::Show', LM::Messages::Quota::Show.new.call)
      usage = @output.check('Messages::Quota::Consumption', LM::Messages::Quota::Consumption.new.call)
      return "Quota failed: #{@output.format_error(quota.failure || usage.failure)}" unless quota.success? && usage.success?

      "Quota: type=#{quota.value![:type]} limit=#{quota.value![:value] || 'none'} used=#{usage.value![:totalUsage]}"
    end

    def push_test_text(event)
      to = event.dig(:source, :groupId) || event.dig(:source, :userId)
      return 'No target ID in event source' if to.blank?

      retry_key = SecureRandom.uuid
      messages = [LM::UI.text("Push + retry_key test (#{retry_key})")]
      checked(LM::Messages::Push, to:, messages:, retry_key:) do
        dup = LM::Messages::Push.new.call(to:, messages:, retry_key:)
        "Push succeeded. Duplicate retry_key returned 409=#{dup.failure? && dup.failure.is_a?(LM::ApiError) && dup.failure.duplicate_retry_key?}"
      end
    end

    def mark_read_text(event)
      token = event.dig(:message, :markAsReadToken)
      return 'No markAsReadToken in event (enable Chat mode in LINE OA Manager).' if token.blank?

      checked(LM::Chats::MarkAsRead, mark_as_read_token: token) { 'Chats::MarkAsRead succeeded!' }
    end

    def link_token_text(event)
      with_user(event) { |id| checked(LM::Users::LinkToken::Create, user_id: id) { |b| "Link token issued: #{@output.mask(b[:linkToken])}" } }
    end

    def attach_rich_menu_text(event)
      with_user(event) do |user_id|
        cleanup!
        lifecycle = RichMenuLifecycle.new(output: @output).tap { |l| l.create_and_link(user_id:) }
        unless lifecycle.linked_user_id
          lifecycle.cleanup!
          return 'Rich menu setup failed; partial resources cleaned up.'
        end

        @rich_menu_mutex.synchronize { @active_rich_menu = lifecycle }
        "Linked rich menu #{lifecycle.rich_menu_id}. Tap right half or send 'richmenu clean' to remove."
      end
    end

    def clean_rich_menu_text(_event = nil)
      cleanup! ? 'Test rich menu unlinked and deleted.' : 'No active test rich menu.'
    end

    def inspect_group_text(event)
      group_id = event.dig(:source, :groupId)
      return 'Send "group" inside a group chat.' if group_id.blank?

      checked(LM::Groups::Summary::Show, group_id:) { |s| "Group: #{s[:groupName]} (#{group_id})\n#{group_member_summary(group_id, event.dig(:source, :userId))}" }
    end

    def download_text(event)
      id = event.dig(:message, :id)
      checked(LM::Messages::Content::Show, message_id: id) do |c|
        ["Downloaded #{c[:body].bytesize} bytes (#{c[:content_type]}) -> #{save(id, c)}", check_preview(event, id)].compact.join(' | ')
      end
    end

    def cleanup!
      @rich_menu_mutex.synchronize { @active_rich_menu.tap { @active_rich_menu = nil } }&.tap(&:cleanup!)
    end

    private

    def with_user(event)
      user_id = event.dig(:source, :userId)
      user_id.blank? ? 'No userId in event source' : yield(user_id)
    end

    def checked(op_class, **)
      label = op_class.name.delete_prefix('LineMessaging::')
      result = op_class.new.call(**)
      result.success? ? yield(result.value!).tap { |info| @output.pass(label, info) } : "#{label} failed: #{@output.format_error(@output.check(label, result).failure)}"
    end

    def check_preview(event, message_id)
      return unless %w[image video].include?(event.dig(:message, :type))

      preview = LM::Messages::Content::Preview::Show.new.call(message_id:)
      preview.success? ? "preview=#{preview.value![:body].bytesize}B" : "preview failed: #{@output.format_error(preview.failure)}"
    end

    def save(message_id, content)
      FileUtils.mkdir_p(@media_dir)
      ext = CONTENT_EXTENSIONS.fetch(content[:content_type].to_s.split(';').first.to_s.downcase, 'bin')
      File.join(@media_dir, "#{message_id}.#{ext}").tap { |path| File.binwrite(path, content[:body]) }
    end

    def group_member_summary(group_id, user_id)
      ids = LM::Groups::Members::Ids::Index.new.call(group_id:)
      ids_note = ids.success? ? "members=#{Array(ids.value![:memberIds]).size}" : "memberIds=#{@output.format_error(ids.failure)}"
      return ids_note if user_id.blank?

      member = LM::Groups::Members::Profile::Show.new.call(group_id:, user_id:)
      member_note = member.success? ? "you=#{member.value![:displayName]}" : "member=#{@output.format_error(member.failure)}"

      "#{ids_note} | #{member_note}"
    end
  end
end
