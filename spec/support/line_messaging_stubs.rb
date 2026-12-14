module LineMessagingStubs
  JSON_HEADERS = {
    'Content-Type' => 'application/json',
    'x-line-request-id' => 'req-123456'
  }.freeze

  def line_pattern(path, base: LineMessaging::BASE_URL)
    path.is_a?(Regexp) ? path : /\A#{Regexp.escape("#{base}#{path}")}(\?.*)?\z/
  end

  def stub_line(method, path, body: {}, status: 200, headers: {})
    stub_request(method, line_pattern(path))
      .to_return(status:, body: body.to_json, headers: JSON_HEADERS.merge(headers))
  end

  def stub_line_data(method, path, body:, status: 200, content_type: 'image/jpeg', headers: {})
    response_headers = {
      'Content-Type' => content_type,
      'Content-Length' => body.bytesize.to_s,
      'x-line-request-id' => 'req-data-123'
    }.merge(headers)

    stub_request(method, line_pattern(path, base: LineMessaging::DATA_BASE_URL))
      .to_return(status:, body:, headers: response_headers)
  end

  def a_line_request(method, path, query: nil, body: nil, headers: nil)
    pattern = a_request(method, line_pattern(path))
    return pattern if query.nil? && body.nil? && headers.nil?

    pattern.with(**{ headers: }.compact) do |request|
      (query.nil? || line_query(request) == query) && (body.nil? || line_body(request) == body)
    end
  end

  def a_line_data_request(method, path, body: nil, headers: nil)
    options = { body:, headers: }.compact
    pattern = a_request(method, line_pattern(path, base: LineMessaging::DATA_BASE_URL))

    options.any? ? pattern.with(**options) : pattern
  end

  private

  def line_query(request)
    URI.decode_www_form(request.uri.query.to_s).to_h
  end

  def line_body(request)
    JSON.parse(request.body, symbolize_names: true)
  end
end

RSpec.configure do |config|
  config.include LineMessagingStubs
end
