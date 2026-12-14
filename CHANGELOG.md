# Changelog

## [0.2.0] - 2026-12-14

### Added

- `LineMessaging::Webhooks::Event` structured reader for LINE webhook events (accepts string- or symbol-keyed hashes;
  exposes `chat_id`, `direct?`/`group?`/`room?`, `active?`/`standby?`, `occurred_at`, `quoted_message_id`,
  `quote_token`, `self_mentioned?`, `postback_data`, `postback_params`, `postback_time`).
- `LineMessaging::PostbackData.encode` / `.decode` with LINE's 300-byte postback data limit enforcement.
- `LineMessaging::ApiError#target_unreachable?` for HTTP `403`/`404` permanent target rejections.
- `LineMessaging::UI.truncate`, `LineMessaging::UI::Flex.grid`, wire limit constants (`MAX_ALT_TEXT`, `MAX_TEXT`,
  `Actions::MAX_POSTBACK_DATA_BYTES`, `Actions::MAX_DISPLAY_TEXT`, `Actions::MAX_BUTTON_LABEL`, `QuickReply::MAX_LABEL`),
  and client-side validation in `UI.flex`, `UI::Actions.postback` and `UI::Actions.datetime_picker`.

## [0.1.0] - 2026-12-14

First version of `line-messaging-client` for the LINE Messaging API.

### Added

- `LineMessaging.configure` and fiber-scoped `LineMessaging.with_config` for `channel_id`, `channel_secret`,
  `channel_access_token`, injectable `token_store` and `rate_limiter`, `base_url`, `data_base_url`, `timeout`,
  `open_timeout`, `retries` and optional Faraday `adapter`. No Rails dependency.
- Wire API on `LineMessaging`: cached `connection`, `reset_connections!`, `do_request`, `do_data_request`,
  `last_request_id`, `reset_request_id`, `auth_token`, and error helpers `retryable_read?`, `unapplied?` and
  `delivery_unknown?`.
- Dual authentication: static long-lived `channel_access_token` or stateless v3 token minting (`POST /oauth2/v3/token`)
  cached in `token_store`, serialized per channel slot, refreshed 2 minutes ahead of expiry, and automatically
  refreshed once on HTTP `401`.
- `ApiError` exposing `status`, `request_id` (`X-Line-Request-Id`), `details`, `retry_after`, `throttled?`,
  `quota_exceeded?`, `rate_limited?`, `duplicate_retry_key?` (HTTP 409), `retryable_non_delivery?`,
  `permanent_rejection?` and `transient?`.
- Content-agnostic UI builders returning plain LINE wire hashes: `LineMessaging::UI` (`text`, `flex`, `image`,
  `location`, `sticker`, `sender`), `UI::Flex` (`bubble`, `carousel`, `box`, `text`, `button`, `image`, `separator`,
  `filler`, `icon`, `span`), `UI::Actions` (`postback`, `message`, `uri`, `datetime_picker`, `camera`, `camera_roll`,
  `location`, `rich_menu_switch`, `clipboard`) and `UI::QuickReply` (`build`, `item`).
- `sig/line_messaging.rbs` declaring the public API.
- Operations returning `Dry::Monads::Result`:
  - `AccessTokens::Stateless::Create`, `AccessTokens::Upsert`.
  - Messages: `Reply`, `Push`, `Multicast`, `Broadcast` (with `X-Line-Retry-Key` UUID support), `Validate`,
    `Content::Show`, `Content::Preview::Show`, `Content::Transcoding::Show` (`api-data.line.me`),
    `Quota::Show`, `Quota::Consumption`.
  - Chats: `Chats::Loading::Start`, `Chats::MarkAsRead`.
  - Rich menus: `Index`, `Show`, `Create`, `Delete`, `Validate`, `Image::Upload`, `Image::Show`,
    `Default::Show/Set/Delete`, `Users::Show/Link/Unlink/BulkLink/BulkUnlink`,
    `Aliases::Index/Show/Create/Update/Delete`.
  - Bot, users and groups: `Bot::Show`, `Users::Profile::Show`, `Users::LinkToken::Create`, `Groups::Summary::Show`,
    `Groups::Members::Count::Show`, `Groups::Members::Profile::Show`, `Groups::Members::Ids::Index`, `Groups::Leave`.
  - Webhooks: `Verify` (`X-Line-Signature` HMAC-SHA256), `Parse`, `Endpoint::Show`, `Endpoint::Update`,
    `Endpoint::Test`.
