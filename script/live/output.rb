module Live
  class Output
    attr_reader :failed, :skipped

    def initialize(io: $stdout)
      @io = io
      @passed = 0
      @failed = 0
      @skipped = 0
    end

    def section(title)
      @io.puts "\n== #{title} =="
    end

    def info(message)
      @io.puts message
    end

    def pass(label, detail = nil)
      @passed += 1
      @io.puts format_line('PASS', label, detail)
    end

    def skip(label, reason)
      @skipped += 1
      @io.puts format_line('SKIP', label, reason)
    end

    def fail(label, error)
      @failed += 1
      @io.puts format_line('FAIL', label, format_error(error))
    end

    def check(label, result)
      if result.success?
        detail = block_given? ? yield(result.value!) : nil
        pass(label, detail)
      else
        self.fail(label, result.failure)
      end

      result
    end

    def summary
      @io.puts "\nSummary: #{@passed} passed, #{@skipped} skipped, #{@failed} failed"
    end

    def ok?
      @failed.zero?
    end

    def mask(value)
      text = value.to_s
      return '(empty)' if text.empty?
      return '***' if text.length <= 8

      "#{text[0, 4]}...#{text[-4, 4]} (#{text.length} chars)"
    end

    def format_error(error)
      return error.to_s unless error.is_a?(LineMessaging::ApiError)

      parts = ["HTTP #{error.status}", error.message]
      parts << "request_id=#{error.request_id}" if error.request_id.present?
      parts << "retry_after=#{error.retry_after}s" if error.retry_after
      parts << "details=#{error.details.inspect}" if error.details.any?

      parts.join(' | ')
    end

    private

    def format_line(tag, label, detail)
      req_id = LineMessaging.last_request_id
      suffix = [detail, req_id ? "req=#{req_id}" : nil].compact.join(' | ')
      return "[#{tag}] #{label}" if suffix.empty?

      "[#{tag}] #{label} — #{suffix}"
    end
  end
end
