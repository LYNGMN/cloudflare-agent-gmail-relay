[한국어](README.ko.md) | [English](README.en.md) | [日本語](README.ja.md) | [中文](README.zh.md)

Requirements: a free [Cloudflare](https://dash.cloudflare.com/sign-up) account, a Google account, and Node.js


# Gmail Relay API One-Click Install

A narrow-scope Gmail relay API for AI agents. It allows mail lookup, labels, and filters only, and blocks sending, trash, and permanent deletion. Tokens are kept separate per agent.

## Easy Install

1. Unzip the package.
2. Double-click `install.command` on Mac or `install.bat` on Windows. On Mac, the first time you may need to right-click and choose Open.
3. When the Cloudflare login window opens, sign in and allow access.
4. Enter the number of the account to deploy to from the account table.
5. Paste the three Google secrets one by one. Asterisks show as you type.
6. When `configured: true` appears at the end, you are done.

Agent tokens are generated automatically and stored in the keychain. Re-running reuses the stored tokens.

## Detailed Install

### 1. Google Project and Gmail API

1. Create a project at [Create project](https://console.cloud.google.com/projectcreate).
2. Enable the [Gmail API](https://console.cloud.google.com/apis/library/gmail.googleapis.com).

### 2. Create an OAuth Client

1. Start creating credentials at [Credentials](https://console.cloud.google.com/apis/credentials).
2. Choose Gmail API for the API and User data for the data type.
3. Do not put a Google product name such as Gmail in the app name. Example: `My Agent Mail`.
4. Choose Web application as the application type.
5. Add this authorized redirect URI.

```text
https://developers.google.com/oauthplayground
```

6. Click Create and copy the client ID and secret.

### 3. Add a Test User

1. Open Audience in the [OAuth consent screen](https://console.cloud.google.com/auth/overview).
2. Add your own Gmail as a test user. Without this you get 403 access_denied.

### 4. Get a Refresh Token

1. In [OAuth Playground](https://developers.google.com/oauthplayground), click the gear icon, turn on Use your own OAuth credentials, and enter the client ID and secret.
2. Enter these two scopes and click Authorize APIs.

```text
https://www.googleapis.com/auth/gmail.modify
https://www.googleapis.com/auth/gmail.settings.basic
```

3. Sign in with your account, check both scopes, and continue.
4. Click Exchange authorization code for tokens and copy the Refresh token.

If the consent screen is in testing state, the refresh token may expire after a few days. Redo this step and replace `GOOGLE_REFRESH_TOKEN`.

### 5. Deploy and Secrets

One line in the terminal.

```bash
./install.sh
```

There are five secrets.

```text
MUSE_BEARER_TOKEN
PICKLE_BEARER_TOKEN
GOOGLE_CLIENT_ID
GOOGLE_CLIENT_SECRET
GOOGLE_REFRESH_TOKEN
```

Make the Muse and Pickle tokens different random values of 32 or more characters. A new agent only needs a `NAME_BEARER_TOKEN` secret added. Google secrets are format-checked: the client ID must end with `.apps.googleusercontent.com`, the secret must start with `GOCSPX-`, and the refresh token must start with `1//`.

### 6. Verify

- `GET /health` returning `configured: true` means all secrets are in place.
- Calling the label list without a token must return 401.
- Listing labels with a token means the connection works.
- A 502 or token refresh failure means the refresh token expired or the client values are wrong.

## Guide for AI Agents

Procedure for an agent using this API.

1. First check `GET /health` for `configured: true`.
2. List labels with your own token to confirm the connection. Take the token only from secure storage; never write it in chat, documents, or logs.
3. Before changing mail or creating filters, show the user the scope and target count and get approval.
4. Query the same list once, analyze the snapshot, and do not repeat lookups.
5. After a failed or timed-out change, check the current state by lookup first. The first request may already have applied.

Allowed:

- Mail list lookup, single mail lookup (metadata and body)
- Label list, create, and delete
- Attach and detach labels, batch modify
- Filter list, create, and delete

Refused:

- Mail sending, trash move, permanent deletion, filter forwarding
- Changing system labels such as `TRASH` and `SPAM`

Approval rules:

- Auto-label new mail only within confirmed rules.
- Bulk changes to existing mail, deletion, archiving, and sending only after approval.
- If one token leaks, replace only that agent's token. Do not merge into one shared token.
