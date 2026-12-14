RSpec.describe LineMessaging::ApiError do
  def build_error(status:, body: {}, headers: {})
    response = instance_double(Faraday::Response, status:, body:, headers:)
    described_class.new(response)
  end

  it 'formats message and details together and exposes request_id and retry_after' do
    error = build_error(
      status: 400,
      body: {
        message: 'The request body has 1 error(s)',
        details: [{ message: 'May not be empty', property: 'messages[0].text' }]
      },
      headers: {
        'x-line-request-id' => 'req-999',
        'retry-after' => '15'
      }
    )

    expect(error.status).to eq(400)
    expect(error.request_id).to eq('req-999')
    expect(error.retry_after).to eq(15)
    expect(error.details).to eq([{ message: 'May not be empty', property: 'messages[0].text' }])
    expect(error.message).to eq('The request body has 1 error(s) (messages[0].text: May not be empty)')
    expect(error.permanent_rejection?).to be(true)
    expect(error.transient?).to be(false)
  end

  it 'distinguishes per-second rate limits from monthly quota exhaustion on 429' do
    rate_error = build_error(status: 429, body: { message: 'The API rate limit has been exceeded.' })
    quota_error = build_error(status: 429, body: { message: 'You have reached your monthly limit.' })
    bad_request = build_error(status: 400, body: { message: 'You have reached your monthly limit.' })

    expect(rate_error).to have_attributes(
      throttled?: true,
      rate_limited?: true,
      quota_exceeded?: false,
      retryable_non_delivery?: true,
      permanent_rejection?: false
    )
    expect(quota_error).to have_attributes(
      throttled?: true,
      rate_limited?: false,
      quota_exceeded?: true,
      retryable_non_delivery?: false,
      permanent_rejection?: true
    )
    expect(bad_request.quota_exceeded?).to be(false)
  end

  it 'classifies 401 as retryable, 403 as permanent rejection, 408/500 as transient, and 409 as duplicate retry key' do
    unauthorized = build_error(status: 401, body: { message: 'Authentication failed' })
    forbidden = build_error(status: 403, body: { message: 'Access denied' })
    timeout = build_error(status: 408, body: {})
    server_error = build_error(status: 500, body: {})
    duplicate = build_error(status: 409, body: { message: 'The request has already been accepted.' })

    expect(unauthorized).to have_attributes(retryable_non_delivery?: true, transient?: true, target_unreachable?: false, fatal: false)
    expect(forbidden).to have_attributes(permanent_rejection?: true, target_unreachable?: true, retryable_non_delivery?: false, transient?: false, fatal: true)
    expect(build_error(status: 404, body: { message: 'Not found' }).target_unreachable?).to be(true)
    expect(timeout).to have_attributes(transient?: true, fatal: false, message: '408')
    expect(server_error).to have_attributes(transient?: true, fatal: false, message: '500')
    expect(duplicate).to have_attributes(
      duplicate_retry_key?: true,
      permanent_rejection?: false,
      retryable_non_delivery?: false,
      fatal: false
    )
  end

  it 'reads OAuth error_description, error fallback, and string JSON bodies' do
    with_desc = build_error(status: 400, body: { error: 'invalid_client', error_description: 'invalid client_secret' })
    error_only = build_error(status: 400, body: { error: 'invalid_grant' })
    json_string = build_error(status: 404, body: '{"message":"Not found"}')

    expect(with_desc.message).to eq('invalid client_secret')
    expect(error_only.message).to eq('invalid_grant')
    expect(json_string.message).to eq('Not found')
  end
end
