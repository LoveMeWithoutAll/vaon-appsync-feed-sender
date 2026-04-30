# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Commands

```bash
# Run interactively (prompts for choice)
npm run send

# Send a specific feed (skips choice prompt; loops until user types n/q)
npm run send -- --choice <N>

# Print the request without sending
npm run send -- --dry-run --choice <N>

# AWS profile / region overrides
npm run send -- --choice <N> --profile <name> --region <region>

# Build a single-file macOS executable into dist/
npm run build:sea            # current arch
npm run build:sea:x64        # cross-build x64
npm run build:sea:arm64      # cross-build arm64

# Build + zip a release bundle into releases/
npm run release
```

There is no test suite, linter, or formatter wired up. Verify changes via `--dry-run` before sending.

Authentication uses the user's local AWS CLI (`aws cognito-identity get-open-id-token-for-developer-identity`); the AWS CLI must be installed and authenticated on the host. On HTTP 401/403 or messages matching `unauthorized|expired|invalid token|token expired|forbidden` the sender refreshes the token once and retries automatically (`scripts/send-appsync-feed.cjs:72`, `:172`).

## Architecture

This is a CommonJS Node CLI (`type: "module"` in package.json applies only to the `.mjs` build scripts; runtime entrypoints are `.cjs` so `pkg` can bundle them).

### Runtime flow

`scripts/send-appsync-feed.cjs` is the entrypoint and orchestrates one interactive loop iteration:

1. `input-handler.cjs` parses CLI flags and resolves the feed choice (interactive or via `--choice`).
2. `api-request.cjs#getOpenIdTokenForDeveloperIdentity` shells out to `aws` to get a Cognito OpenID token + IdentityId for the hardcoded developer login `vaon-appsync-dispatcher=vaon-feeds-v1-appsync-dispatcher`.
3. `createGeneratedVariables()` produces fresh `id` (UUIDv6 from `uuid-v6.cjs`), `createdAt` (ISO), and `messageId` (`YYYYMMDDHHMMSS`, UTC) for each send.
4. The selected request builder (see below) returns the full GraphQL `variables` object, which is wrapped with `CREATE_FEED_MUTATION` and POSTed to the hardcoded AppSync endpoint with headers `Authorization: Bearer <token>`, `IdentityId`, `X-Aicel-Epic-Username: epic-appsync-dispatcher`.
5. After each successful send the user is prompted to continue or quit; `--choice` is sticky across iterations so only the first choice is asked.

### Adding a new feed type

Each feed has its own builder in `scripts/request-builders/<name>-variables.cjs` that exports a `build...Variables({ id, createdAt, messageId })` function returning the GraphQL variables object (`id`, `feedType`, `title`, `titlePrefix`, `data` (a JSON-stringified payload), `createdAt`, `messageId`).

To wire it up, edit `scripts/send-appsync-feed.cjs`:
- Add the `require` at the top of the file
- Append a new entry to `REQUEST_CHOICES` with the next available `value` (`'1'`..`'5'` are taken), a Korean `label`, and the `buildVariables` function.

Conventions used by the existing builders (follow them for new ones):
- Long Korean text passed in `data` is written inline as `[...].join('\n')` rather than embedding `\n` in string literals — keeps it human-editable. See `scripts/request-builders/market-mid-variables.cjs` and `market-close-variables.cjs`.
- Do not split feed data into a separate JSON file; keep the payload inline in the builder. (Past attempt to extract `market-close-data.json` was rejected.)
- For `titlePrefix`, the project convention is to suffix with ` test` so the receiver can distinguish dispatcher-generated feeds from production.

### Build / packaging

`scripts/build-executable.mjs` invokes `pkg` with target `node18-macos-<arch>` to produce `dist/send-appsync-feed`. The `pkg.scripts` glob in `package.json` (`scripts/**/*.cjs`) is what makes the request-builder modules get bundled — new `.cjs` files under `scripts/` are picked up automatically; other extensions are not. `scripts/cleanup-sea-artifacts.mjs` removes the SEA intermediate `.base`/`.blob` files after the build.

`scripts/package-macos-release.sh` (run via `npm run release`) copies the binary into `releases/vaon-appsync-feed-macos-<timestamp>/`, generates `send-appsync-feed.command`, `quick-start.command` (which runs `xattr -dr com.apple.quarantine`), and `README-USER.txt`, then zips the folder. The user-facing choice list inside `README-USER.txt` is hardcoded — update it when adding a new choice.
