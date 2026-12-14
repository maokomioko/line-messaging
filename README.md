# line-messaging-client

A Ruby client for the [LINE Messaging API](https://developers.line.biz/en/docs/messaging-api/overview/). Each endpoint
is one operation class returning a [dry-monads](https://dry-rb.org/gems/dry-monads/) `Result`. The gem is
framework-free and content-agnostic: it speaks LINE wire vocabulary only, and lets the host supply credentials, token
storage and rate limiting.

Requires Ruby 4.0 or later.

> **Status:** read-only endpoints, stateless token minting and Flex message validation verified live against a LINE
> Official Account with recorded VCR cassettes in `spec/fixtures/cassettes`.

## Installation

```ruby
# Gemfile
gem 'line-messaging-client'
```

Bundler loads it for you. Outside Bundler, `require 'line_messaging'`.

## Configuration

### Option 1: Long-lived channel access token

```ruby
LineMessaging.configure do |config|
  config.channel_secret = ENV.fetch('LINE_CHANNEL_SECRET')
  config.channel_access_token = ENV.fetch('LINE_CHANNEL_ACCESS_TOKEN')
end
```

### Option 2: Stateless v3 channel access tokens (auto-minted and cached)

Omit `channel_access_token` and provide `channel_id` + `channel_secret`. The client mints 15-minute stateless tokens
via `POST /oauth2/v3/token`, caches them in `token_store`, and refreshes them 2 minutes ahead of expiry.

```ruby
LineMessaging.configure do |config|
  config.channel_id = ENV.fetch('LINE_CHANNEL_ID')
  config.channel_secret = ENV.fetch('LINE_CHANNEL_SECRET')
  config.token_store = MyTokenStore.new
  config.rate_limiter = MyRateLimiter.new
end
```

| Setting | Default | What it does |
| --- | --- | --- |
| `channel_id` | `nil` | Messaging API channel ID (required for stateless v3 token minting). |
| `channel_secret` | `nil` | Channel secret (used for webhook `X-Line-Signature` verification and stateless token minting). |
| `channel_access_token` | `nil` | Long-lived channel access token. When set, used directly without minting. |
| `token_store` | `LineMessaging::MemoryTokenStore` | Holds cached stateless access tokens across calls. |
| `rate_limiter` | `LineMessaging::MemoryRateLimiter` | Client-side request throttling per channel. |
| `rate_limit` | `2000` | Allowed requests per `rate_interval` (`nil` disables client-side throttling). |
| `rate_interval` | `1.second` | Window for `rate_limit`. |
| `base_url` | `https://api.line.me/` | JSON API root. |
| `data_base_url` | `https://api-data.line.me/` | Binary media API root (`Messages::Content` (`Show`, `Preview::Show`, `Transcoding::Show`) and `RichMenus::Image`). |
| `timeout` | `20` | Request read timeout in seconds. |
| `open_timeout` | `5` | TCP/TLS connection open timeout in seconds. |
| `retries` | `3` | Retry count on transient `GET` failures (502/503/504 and network errors). |
| `adapter` | `nil` | Optional Faraday adapter (e.g. `:net_http_persistent`, `:async_http`, or `[:net_http_persistent, { pool_size: 10 }]`) for persistent HTTP keep-alive pools; connections are cached per transport config. |

For multi-channel apps, override settings per fiber without mutating global config:

```ruby
LineMessaging.with_config(channel_id: other_id, channel_secret: other_secret, channel_access_token: nil) do
  LineMessaging::Bot::Show.new.call
end
```

The default memory store and rate limiter are per-process. Inject shared stores in multi-process apps:

```ruby
class MyTokenStore
  # Returns an object responding to #access_token and #expires_at, or nil when absent/expired.
  def read(slot_key); end

  # Persists the token and returns an object responding to #access_token.
  def save(slot_key:, access_token:, expires_at:); end
end

class MyRateLimiter
  # Raises LineMessaging::ThrottledError.new(key:, threshold:, interval:, retry_after:) when exceeded.
  def throttle!(key:, threshold:, interval:); end
end
```

## Usage

Operations live under `LineMessaging::<Resource>::<Action>`. Build a fresh instance for every call:

```ruby
result = LineMessaging::Bot::Show.new.call

if result.success?
  result.value!   # => { userId: 'U...', basicId: '@...', displayName: '...', ... }
else
  result.failure  # => a LineMessaging::Error or Faraday::Error
end
```

`call` never raises; it returns `Success(value)` or `Failure(error)`. `call!` returns the `Success` and raises the
failure. Response bodies come back as hashes with symbol keys in LINE's field names. `LineMessaging.last_request_id`
returns the `X-Line-Request-Id` header from the last call on the current fiber.

| Operation | What it does |
| --- | --- |
| `Messages::Reply`, `Push`, `Multicast`, `Broadcast` | Send up to 5 messages (raw hashes or `UI` hashes). `Push`, `Multicast` and `Broadcast` accept `retry_key:` (UUID). |
| `Messages::Validate` | Validate message JSON against LINE (`reply`, `push`, `multicast`, `broadcast`) without sending. |
| `Messages::Content::Show`, `Preview::Show`, `Transcoding::Show` | Download binary media/previews and check video/audio transcoding status on `api-data.line.me`. |
| `Messages::Quota::Show`, `Quota::Consumption` | Monthly push quota and current usage. |
| `Chats::Loading::Start`, `Chats::MarkAsRead` | 1-on-1 loading indicator (5–60s in 5s steps) and read receipts. |
| `RichMenus::Index`, `Show`, `Create`, `Delete`, `Validate` | Manage rich menu definitions. |
| `RichMenus::Image::Upload`, `Image::Show` | Upload/download rich menu JPEG/PNG images via `api-data.line.me`. |
| `RichMenus::Default::Show`, `Set`, `Delete` | Manage the default rich menu for all users. |
| `RichMenus::Users::Show`, `Link`, `Unlink`, `BulkLink`, `BulkUnlink` | Assign or remove rich menus for one user or up to 500 users. |
| `RichMenus::Aliases::Index`, `Show`, `Create`, `Update`, `Delete` | Manage aliases for client-side rich menu tab switching. |
| `Bot::Show` | Bot profile and settings (`GET /v2/bot/info`). |
| `Users::Profile::Show`, `Users::LinkToken::Create` | User profile lookup and Account Link token issuance. |
| `Groups::Summary::Show`, `Members::Count::Show`, `Members::Profile::Show`, `Members::Ids::Index`, `Leave` | Group chat inspection and leaving. |
| `Webhooks::Verify`, `Webhooks::Parse` | Verify `X-Line-Signature` on raw body and parse events. |
| `Webhooks::Endpoint::Show`, `Update`, `Test` | Read, update and test the webhook endpoint URL. |
| `AccessTokens::Stateless::Create`, `AccessTokens::Upsert` | Mint and cache stateless v3 access tokens. |

## Building interactive UI (content-agnostic)

Every message operation accepts plain LINE message hashes. `LineMessaging::UI` provides thin builders that return plain
symbol-keyed LINE hashes so you can compose Flex cards, carousels, quick replies and actions (or mix raw Flex Simulator
JSON directly):

```ruby
card = LineMessaging::UI::Flex.bubble(
  header: LineMessaging::UI::Flex.box(
    layout: 'vertical',
    contents: [LineMessaging::UI::Flex.text('ACTION REQUIRED', weight: 'bold', size: 'xs', color: '#B45309')]
  ),
  body: LineMessaging::UI::Flex.box(
    layout: 'vertical',
    spacing: 'sm',
    contents: [
      LineMessaging::UI::Flex.text('Unit 302 — Request #42', weight: 'bold', size: 'lg', wrap: true),
      LineMessaging::UI::Flex.text('Can you finish by 12:00?', size: 'sm', color: '#4B5563', wrap: true)
    ]
  ),
  footer: LineMessaging::UI::Flex.box(
    layout: 'vertical',
    spacing: 'sm',
    contents: [
      LineMessaging::UI::Flex.button(
        style: 'primary',
        action: LineMessaging::UI::Actions.postback(label: 'Confirm 12:00', data: 'req=42&choice=yes', display_text: 'Confirmed 12:00')
      ),
      LineMessaging::UI::Flex.button(
        style: 'secondary',
        action: LineMessaging::UI::Actions.datetime_picker(label: 'Suggest time', data: 'req=42&choice=time', mode: 'time')
      )
    ]
  )
)

quick_reply = LineMessaging::UI::QuickReply.build(
  LineMessaging::UI::Actions.camera(label: 'Take photo'),
  LineMessaging::UI::Actions.camera_roll(label: 'Choose photo')
)

message = LineMessaging::UI.flex(alt_text: 'Unit 302 request', contents: card, quick_reply:)

LineMessaging::Messages::Push.new.call(
  to: user_id,
  messages: [message],
  retry_key: SecureRandom.uuid
)
```

LIFF webviews open directly from any `UI::Actions.uri(label: 'Open checklist', uri: 'https://liff.line.me/...')`.

## Webhooks

Pass the **raw, unparsed** request body string to `Webhooks::Verify` or `Webhooks::Parse`:

```ruby
parsed = LineMessaging::Webhooks::Parse.new.call(
  headers: request.headers,
  body: request.raw_post
)

if parsed.success?
  parsed.value![:events].each do |event|
    # Deduplicate on event[:webhookEventId] and process asynchronously.
  end
end
```

## Errors & retries

| Class | When it occurs |
| --- | --- |
| `LineMessaging::ArgumentError` | Arguments are unusable before any HTTP call. Returned as `Failure` by `Operation#call`; raised by `call!`, `UI` builders, and `do_request`. |
| `LineMessaging::ApiError` | LINE answered with a non-2xx status. Exposes `#status`, `#request_id`, `#details`, `#retry_after`, `#throttled?`, `#quota_exceeded?`, `#rate_limited?`, `#duplicate_retry_key?`. |
| `LineMessaging::ThrottledError` | The injected rate limiter refused the request before sending. |
| `LineMessaging::Error` | Parent of the three above, also used for webhook signature / parse refusals. |

Only `GET` requests are retried automatically (on network failures and 502/503/504). Writes are sent once; pass a UUID
`retry_key:` on `Push`, `Multicast` or `Broadcast` for idempotent retries:

```ruby
LineMessaging.unapplied?(error)        # safe to retry even without a retry key
LineMessaging.delivery_unknown?(error) # retry with the same X-Line-Retry-Key
LineMessaging.retryable_read?(error)   # transient read failure
```

When retrying with `retry_key:`, HTTP `409 Conflict` (`error.duplicate_retry_key?`) means LINE already accepted an
earlier attempt.

## Type signatures

The gem ships RBS for its public API in `sig/line_messaging.rbs`. `rbs collection install` picks it up from your
`Gemfile.lock`.

## Development

```sh
bundle install
bundle exec rake        # specs and RuboCop
bundle exec rspec       # specs only
bundle exec rubocop -A  # autocorrect; review every change
```

### Live testing against a real LINE Official Account

`bin/live` exercises the client directly against a real channel without shipping inside the gem. Put
`LINE_CHANNEL_ID`, `LINE_CHANNEL_SECRET`, and optionally `LINE_CHANNEL_ACCESS_TOKEN` / `LINE_TEST_USER_ID` in a
git-ignored `.env` (or export them in the shell):

```sh
bundle exec bin/live read                                          # read-only checks (zero quota)
bundle exec bin/live webhook --set-webhook https://<host>/webhook  # interactive bot behind ngrok / tailscale funnel
bundle exec bin/live write --to U...                               # outbound write checks against one test user
bundle exec bin/live exec 'LineMessaging::Bot::Show.new.call'      # one-off ad-hoc call
```

Run `bundle exec bin/live --help` for flags (`--stateless`, `--user`, `--pause`, etc.).

## Releasing

1. Bump `LineMessaging::VERSION` in `lib/line_messaging/version.rb` and move `Unreleased` notes in `CHANGELOG.md` under
   the new version.
2. Commit and run `bundle exec rake`.
3. Run `gem signin` once per machine (MFA is required).
4. Run `bundle exec rake release`.

## License

MIT. See [LICENSE](LICENSE).
