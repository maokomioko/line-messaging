# AGENTS.md

Working rules for coding agents in `line-messaging-client`. Claude Code and Codex read this file in place of
`CLAUDE.md`; `.github/copilot-instructions.md` points here.

`line-messaging-client` (module `LineMessaging`, `require 'line_messaging'`) is a host-agnostic, content-agnostic Ruby
client for the LINE Messaging API. It has no Rails dependency; the host injects credentials, token storage and the rate
limiter via `LineMessaging.configure`. `README.md` is the public guide and holds the release steps.

## Layout

- `lib/line_messaging/client.rb` holds the wire API (`connection`, `do_request` for `api.line.me`, `do_data_request`
  for `api-data.line.me`, `last_request_id`, error classification); injected settings sit in `config.rb`.
- `lib/line_messaging/operation.rb` is the monadic base: `#call` returns a `Dry::Monads::Result`, `#call!` raises on
  failure.
- One operation per endpoint, `lib/line_messaging/<resource>/<action>.rb` (`LineMessaging::<Resource>::<Action>`).
- `lib/line_messaging/ui/` holds thin, content-agnostic builders that return plain LINE wire-format hashes.
- `sig/line_messaging.rbs` holds the public RBS signatures; keep them aligned with the inline `# @rbs` annotations.

## Boundary

- Domain vocabulary, message copy, business workflows and state transitions stay in the host. The gem speaks LINE wire
  vocabulary only (`replyToken`, `userId`, `groupId`, Flex boxes/bubbles, postback data, rich menus).
- Token persistence stays in the host behind the injected `token_store`.
- Error reporting stays in the host: operations return `Failure(error)`.
- No `Rails`, no app constants — ActiveSupport core extensions are fine.

## Commands

- Test: `bundle exec rspec` (offline) or `bundle exec rake` (specs + RuboCop)
- Lint: `bundle exec rubocop` (or `-A` to autocorrect — review every change)
- RBS check: with the `rbs` CLI installed separately (not in the Gemfile), use `rbs -I sig validate` or
  `rbs parse sig/line_messaging.rbs` for syntax only.
- Diff hygiene: `git diff --check`

## Coding style

- Ruby 4.0, 2-space indent, standard `def ... end` (no endless methods), no `Data.define`.
- Blank line before `super`, guard clauses (unless immediately after a single one-line local assignment), final return
  values and `Success(...)`, including after `argument!` guards in two-line operations.
- Operations: `LineMessaging::<Resource>::<Action>`, `include LineMessaging::Operation`, `def call(...)`, validate
  arguments up front with `argument!` before any network call, invoke with a fresh instance (`Op.new.call(...)`).
- Use `request(...)` for JSON, including media transcoding status (`url: ::LineMessaging.config.data_base_url`).
  Use `data_request(...)` for binary transfers or `download(path)` for the body and content metadata.
- Anchor top-level RBS names with `::`.
- Read the [LINE skill](.agents/skills/line-messaging/SKILL.md) before changing endpoints, webhooks, token
  handling or UI builders, making live calls or recording cassettes.

## Testing & live calls

- Confirm first before making live LINE API calls, changing the webhook URL, or sending messages to any chat.
  Check the [live CLI side effects](README.md#live-testing-against-a-real-line-official-account) before `bin/live`.
- Mirror the source tree: `spec/line_messaging/<resource>/<action>_spec.rb`.
- Unit specs stub LINE with `stub_line` / `stub_line_data` and assert requests with `a_line_request` /
  `a_line_data_request`.
- VCR cassettes use `allow_unused_http_interactions: false` and scrub `Authorization`, `client_secret`, `access_token`,
  `X-Line-Signature`, and `userId` / sensitive identifiers before commit.

## Commits & pull requests

- Enforced by `.githooks/commit-msg`:
  - **Subject only, no body, no tool attribution trailers:** `<type>: <area> - <lowercase summary>`
  - Lowercase after `<type>: `, no trailing period, under ~50 characters.
  - Allowed types: `feat`, `fix`, `hotfix`, `chore`, `refactor`, `misc`, `dev`, `docs`, `devops`.
- PR titles and bodies follow the `coexist` skill (github.com/Paul-Bob/coexist).
- Ensure `bundle exec rake` passes before pushing.
