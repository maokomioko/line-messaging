---
name: line-messaging
description: "LINE Messaging API behaviour that the code does not show. Load before changing endpoints, auth tokens, webhooks, UI builders, before a live LINE call, and before recording a cassette."
---

# LINE Messaging API

`line-messaging-client` wraps the LINE Messaging API (`api.line.me` and `api-data.line.me`). Each operation's comment
notes endpoint-specific constraints; this file covers platform rules across operations.

## Hosts

- JSON API: `https://api.line.me/` (messages, rich menus, bot info, profiles, groups, webhooks, OAuth tokens).
- `https://api-data.line.me/` serves binary media and rich menu images, but transcoding status is JSON.
  Use `request` with `url: ::LineMessaging.config.data_base_url` for status. For binary transfers,
  `do_data_request` passes non-2xx JSON error bodies to `LineMessaging::ApiError`.

## Tokens

- **Long-lived channel access token:** never expires until reissued; only 1 active per channel. Configured directly via
  `config.channel_access_token` and sent without minting.
- **Stateless channel access token (`POST /oauth2/v3/token`):** minted from `channel_id` + `channel_secret` with
  `grant_type=client_credentials` (`application/x-www-form-urlencoded`). Valid for 15 minutes (`expires_in: 900`),
  unlimited concurrent tokens, cannot be revoked individually. `AccessTokens::Upsert` caches it in `config.token_store`
  and refreshes 2 minutes before expiry.
- A 401 on an authenticated request with no long-lived token triggers one forced mint. If it succeeds, the
  client repeats the original request once, including writes. Test both the replay and a failed mint.

## Messages, retries and quotas

- Up to 5 message objects per `Reply`, `Push`, `Multicast` (max 500 userIds) or `Broadcast` call.
- `Reply` uses the webhook event's `replyToken`: single-use, short TTL (~1 minute), and **free** (does not consume
  monthly push message quota).
- LINE **cannot edit a sent message in place**. Interactive buttons (`postback`, `datetimepicker`) stay clickable in
  history, so the host must handle postback payloads idempotently and reply with the updated receipt.
- For `Push`, `Multicast` and `Broadcast`, pass `retry_key:` (UUID sent as `X-Line-Retry-Key`) on the first attempt.
  Reuse that UUID, recipient and payload when retrying the same send. A 409 on a keyed retry means LINE **already
  accepted** it, not that the recipient received it. Do not resend with a fresh UUID. `ApiError#duplicate_retry_key?`
  checks only the status; `unapplied?` and `delivery_unknown?` both return false for any 409.
- HTTP `429 Too Many Requests` is returned for both per-second rate limits (`ApiError#rate_limited?`) and monthly quota
  exhaustion (`"You have reached your monthly limit."`, `ApiError#quota_exceeded?`). The client returns `429`
  immediately. Network and 502/503/504 retries apply only to GETs, separate from the 401 recovery above.
- `Messages::Validate` (`POST /v2/bot/message/validate/{reply,push,multicast,broadcast}`) validates Flex/Template/QuickReply
  JSON against LINE without delivering anything or consuming quota.

## Webhooks

- Every webhook delivery is an HTTPS `POST` with `X-Line-Signature`: Base64 HMAC-SHA256 of the **raw unparsed request
  body** keyed by `channel_secret`. Always pass the raw request body string to `Webhooks::Verify` / `Webhooks::Parse`.
- Respond `200 OK` within 2 seconds and process asynchronously.
- Deduplicate on `event[:webhookEventId]`, not `isRedelivery`: the first delivery may have failed before storage.
  `Webhooks::Event` accepts string or symbol keys after a job round trip. It reads an event, not its signature;
  verify the raw delivery with `Webhooks::Parse` before enqueueing.
- `Chats::Loading::Start` only works in 1-on-1 chats (`loadingSeconds` in `5..60` in increments of 5).
- `Chats::MarkAsRead` requires Chat mode enabled in LINE Official Account Manager.

## Rich menus and LIFF

- Rich menus can be set globally (`RichMenus::Default::Set`) or linked per user (`RichMenus::Users::Link`), and switched
  client-side via aliases (`RichMenus::Aliases::Create` + `UI::Actions.rich_menu_switch`).
- Rich menu images must be JPEG or PNG, <= 1 MB, uploaded via `api-data.line.me` (`RichMenus::Image::Upload`).
- LIFF apps live on a LINE Login channel rather than the Messaging API channel; bots open them via standard `uri`
  actions (`UI::Actions.uri(label: ..., uri: 'https://liff.line.me/...')`).

## Testing & cassettes

- There is no LINE sandbox; every live call hits a real Official Account channel.
- Only record cassettes with read-only endpoints (`Bot::Show`, `Messages::Quota::Show`, `Messages::Quota::Consumption`,
  `Webhooks::Endpoint::Show`, `RichMenus::Index`, `RichMenus::Aliases::Index`, `Messages::Validate`,
  `AccessTokens::Stateless::Create`). Never send live messages or modify webhook URLs in specs.
- Scrub `Authorization`, `client_secret`, `access_token`, `endpoint` URLs, and channel/user IDs before committing cassettes.
