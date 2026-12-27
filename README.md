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

Run `bundle install`. In a script, `require 'line_messaging'`. Apps that call `Bundler.require` can use the
gem's `line-messaging-client` entry point.

## Configuration

Choose one authentication method. The gem reads the settings you pass to `configure`; the environment
variable names below are examples for your app.

### Option 1: Long-lived channel access token

A token alone is enough for outbound requests. To verify incoming webhooks, also set `channel_secret`.

```ruby
LineMessaging.configure do |config|
  config.channel_access_token = ENV.fetch('LINE_CHANNEL_ACCESS_TOKEN')
  config.channel_secret = ENV['LINE_CHANNEL_SECRET']
end
```

### Option 2: Stateless v3 channel access tokens (auto-minted and cached)

Omit `channel_access_token` and provide `channel_id` + `channel_secret`. The client mints 15-minute stateless tokens
via `POST /oauth2/v3/token`, caches them in `token_store`, and refreshes them 2 minutes ahead of expiry.

```ruby
LineMessaging.configure do |config|
  config.channel_id = ENV.fetch('LINE_CHANNEL_ID')
  config.channel_secret = ENV.fetch('LINE_CHANNEL_SECRET')
end
```

### Settings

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

For multi-channel apps, set `channel_id` for each channel: it keys both the token store and the limiter.
Channels without an ID share the `default` key. Override settings per fiber without mutating global config.
Clear an inherited long-lived token explicitly when switching to stateless authentication:

```ruby
LineMessaging.with_config(channel_id: other_id, channel_secret: other_secret, channel_access_token: nil) do
  LineMessaging::Bot::Show.new.call
end
```

The defaults are per process. To share state across workers, inject adapters with these contracts:

- `config.token_store.read(slot_key)` returns an object with `access_token` and `expires_at`, or `nil` for
  absent or expired tokens. `save(slot_key:, access_token:, expires_at:)` persists and returns the token.
- `config.rate_limiter.throttle!(key:, threshold:, interval:)` raises
  `LineMessaging::ThrottledError.new(key:, threshold:, interval:, retry_after:)` when the limit is exceeded.

## Usage

Operations live under `LineMessaging::<Resource>::<Action>`. Build a fresh instance for every call.
`Bot::Show` checks which Official Account the credentials belong to without sending a message. It contacts LINE:

```ruby
result = LineMessaging::Bot::Show.new.call

if result.success?
  result.value!   # => { userId: 'U...', basicId: '@...', displayName: '...', ... }
else
  result.failure  # => a LineMessaging::Error or Faraday::Error
end
```

`call` catches `StandardError` and returns `Success(value)` or `Failure(error)`. `call!` raises the original
error on failure and returns a `Success` on success; use `call!(...).value!` to unwrap it. JSON objects use
symbol keys in LINE's field names. Binary downloads return `body`, `content_type` and `content_length`.
`LineMessaging.last_request_id` is reset at the start of each operation on the current fiber; capture it
before the next call.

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
confirmation = LineMessaging::PostbackData.encode(req: 42, choice: 'yes')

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
        action: LineMessaging::UI::Actions.postback(
          label: 'Confirm 12:00', data: confirmation, display_text: 'Confirmed 12:00'
        )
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
```

Building the message is local. To validate the payload against LINE without delivering it or consuming push
quota, use `LineMessaging::Messages::Validate.new.call(type: :push, messages: [message])`.

The next example **sends a real message**. Use an approved test recipient. Generate the UUID once per logical
send and keep it with the recipient and payload for any retry.

```ruby
require 'securerandom'

retry_key = SecureRandom.uuid
result = LineMessaging::Messages::Push.new.call(
  to: ENV.fetch('LINE_TEST_USER_ID'), messages: [message], retry_key:
)
```

LIFF webviews open directly from any `UI::Actions.uri(label: 'Open checklist', uri: 'https://liff.line.me/...')`.

## Webhooks

`Webhooks::Parse` verifies `X-Line-Signature` with the channel secret **before** parsing JSON. Pass the raw
body, not reserialized parameters. Use `Webhooks::Verify` alone if you only need the signature check.
For example, in a Rails controller:

```ruby
def create
  parsed = LineMessaging::Webhooks::Parse.new.call(
    headers: request.headers,
    body: request.raw_post
  )
  return head :unauthorized if parsed.failure?

  parsed.value![:events].each do |event|
    LineEventJob.perform_later(event)
  end
  head :ok
end
```

`LineEventJob` is your app's job. A signed verification ping can have no events. In the worker, wrap each
event hash in `LineMessaging::Webhooks::Event.new(event)` to read `webhook_event_id`, `chat_id`, `reply_token`
and `postback_data` with either string or symbol input keys. Deduplicate by event ID before acting. A
redelivery may be the first copy your worker sees.

`LineMessaging::PostbackData.encode` limits form-encoded data to 300 bytes. `LineMessaging::PostbackData.decode(confirmation)`
returns `{ "req" => "42", "choice" => "yes" }` for the button above. Check the sender's permission and the
current request state before acting: an old button can be tapped again.

## Errors & retries

| Class | When it occurs |
| --- | --- |
| `LineMessaging::ArgumentError` | Arguments are unusable before any HTTP call. Returned as `Failure` by `Operation#call`; raised by `call!`, `UI` builders, and `do_request`. |
| `LineMessaging::ApiError` | LINE answered with a non-2xx status. Exposes `#status`, `#request_id`, `#details`, `#retry_after`, `#throttled?`, `#quota_exceeded?`, `#rate_limited?`, `#duplicate_retry_key?`. |
| `LineMessaging::ThrottledError` | The injected rate limiter refused the request before sending. |
| `LineMessaging::Error` | Parent of the three above, also used for webhook signature / parse refusals. |

Only `GET` requests retry network failures or 502/503/504 responses. Authentication recovery is separate:
after a 401 in stateless mode, the client forces a token refresh and, if successful, repeats the request
once, **including writes**. A configured long-lived token disables that recovery.

For `Push`, `Multicast` and `Broadcast`, supply `retry_key:` on the first attempt. After a failure:

```ruby
LineMessaging.unapplied?(error)        # not applied; some rejections are permanent
LineMessaging.delivery_unknown?(error) # for keyed sends, reuse the original key and payload
LineMessaging.retryable_read?(error)   # transient read failure
```

A 409 on a keyed retry (`error.duplicate_retry_key?`) means LINE already accepted an earlier attempt.
Don't send again with a fresh UUID. A 429 is not retried automatically: distinguish temporary rate limiting
(`rate_limited?`) from monthly quota exhaustion (`quota_exceeded?`). `Reply` takes a single-use reply token,
not a retry key.

## Type signatures

The gem ships RBS for its public API in `sig/line_messaging.rbs`. `rbs collection install` picks it up from your
`Gemfile.lock`.

## Development

Use the Ruby version in [.ruby-version](.ruby-version) and Bundler. The specs use WebMock and recorded VCR
cassettes. Leave live channel credentials out of the test environment.

```sh
bundle install
bundle exec rake        # specs and RuboCop
bundle exec rspec       # specs only
bundle exec rubocop -A  # autocorrect; review every change
```

### Live testing against a real LINE Official Account

[bin/live](bin/live) runs from the repository, not the installed gem. **There is no sandbox.** Use a dedicated
test channel and get approval before any live call. `bundle exec bin/live --help` lists commands without
connecting. Add `--help` after a command for its flags.

The CLI loads the git-ignored `.env` (or `--env FILE`); existing shell variables take precedence. Use
`LINE_CHANNEL_ACCESS_TOKEN` or `LINE_CHANNEL_ID` plus `LINE_CHANNEL_SECRET`. `--stateless` ignores the
long-lived token. The webhook bot always needs `LINE_CHANNEL_SECRET`.

- `bundle exec bin/live read` checks channel settings and validates payloads without sending messages. It
  also tests token minting whenever both ID and secret are set. `--user` / `--group` or `LINE_TEST_USER_ID` /
  `LINE_TEST_GROUP_ID` add profile and group checks.
- `bundle exec bin/live write --skip-richmenu` targets `LINE_TEST_USER_ID` (override with `--to USER_ID`).
  It issues a link token, starts a loading indicator and sends push and multicast messages, consuming quota.
  Omitting `--skip-richmenu` also links and then unlinks a test menu; cleanup does **not** restore a previous
  per-user assignment. `--pause` lets you inspect the menu before cleanup.
- `bundle exec bin/live webhook` listens on `127.0.0.1:4567` (`POST /webhook`, `GET /health`). The bot replies
  to messages and can save inbound media under `tmp/live_media/`. `--set-webhook URL` changes and tests the
  **channel-wide** endpoint. Record its previous value first. On graceful shutdown the runner attempts to
  restore a known, nonempty previous URL. Verify it afterward, especially after an interruption.
- `bundle exec bin/live exec 'LineMessaging::Bot::Show.new.call'` evaluates Ruby with live credentials.
  Only supply trusted code; keep output containing identifiers, tokens or endpoint URLs private.

## Releasing

1. Bump `LineMessaging::VERSION` in `lib/line_messaging/version.rb` and move `Unreleased` notes in `CHANGELOG.md` under
   the new version.
2. Commit and run `bundle exec rake`.
3. Run `gem signin` once per machine (MFA is required).
4. Run `bundle exec rake release`.

## License

MIT. See [LICENSE](LICENSE).
