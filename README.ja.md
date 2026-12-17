[한국어](README.ko.md) | [English](README.en.md) | [日本語](README.ja.md) | [中文](README.zh.md)

必要なもの: [Cloudflare](https://dash.cloudflare.com/sign-up) 無料アカウント、Google アカウント、Node.js


# Gmail 中継 API ワンクリックインストール

AI エージェント向けの狭い範囲の Gmail 中継 API。メール 조회、ラベル、フィルターだけを許可し、送信、ゴミ箱、完全削除はブロックする。トークンはエージェントごとに分ける。

## 簡単なインストール

1. 圧縮ファイルを展開する。
2. Mac は `install.command`、Windows は `install.bat` をダブルクリックする。Mac では初回のみ右クリック → 開くが必要な場合がある。
3. Cloudflare のログイン画面が出たらログインして許可する。
4. アカウント表からデプロイ先のアカウント番号を入力する。
5. Google の秘密値を3つ順に貼り付ける。入力するとアスタリスクが文字数分表示される。
6. 最後に `configured: true` が出れば完了。

エージェントトークンは自動生成してキーチェーンに保存する。再実行時は保存済みトークンをそのまま使う。

## 詳細なインストール

### 1. Google プロジェクトと Gmail API

1. [プロジェクト作成](https://console.cloud.google.com/projectcreate)でプロジェクトを作る。
2. [Gmail API](https://console.cloud.google.com/apis/library/gmail.googleapis.com)を有効にする。

### 2. OAuth クライアント作成

1. [認証情報](https://console.cloud.google.com/apis/credentials)で認証情報の作成を始める。
2. API は Gmail API、データはユーザーデータを選ぶ。
3. アプリ名に Gmail のような Google 製品名を入れない。例: `My Agent Mail`。
4. アプリケーションの種類はウェブアプリケーションを選ぶ。
5. 承認済みリダイレクト URI に以下を入れる。

```text
https://developers.google.com/oauthplayground
```

6. 作成を押し、クライアント ID とシークレットをコピーする。

### 3. テストユーザー追加

1. [OAuth 同意画面](https://console.cloud.google.com/auth/overview)で対象（Audience）を開く。
2. テストユーザーに自分の Gmail を追加する。入れないと 403 access_denied になる。

### 4. リフレッシュトークン取得

1. [OAuth Playground](https://developers.google.com/oauthplayground) 右上の歯車から Use your own OAuth credentials をオンにし、クライアント ID とシークレットを入れる。
2. 以下の2つのスコープを入れて Authorize APIs を押す。

```text
https://www.googleapis.com/auth/gmail.modify
https://www.googleapis.com/auth/gmail.settings.basic
```

3. 自分のアカウントでログインし、両方のスコープにチェックして続行する。
4. Exchange authorization code for tokens を押して Refresh token をコピーする。

同意画面がテスト状態だとリフレッシュトークンは数日で期限切れになる場合がある。そのときはこの手順だけやり直して `GOOGLE_REFRESH_TOKEN` を交換する。

### 5. デプロイと秘密値

ターミナルで1行。

```bash
./install.sh
```

秘密値は5つ。

```text
MUSE_BEARER_TOKEN
PICKLE_BEARER_TOKEN
GOOGLE_CLIENT_ID
GOOGLE_CLIENT_SECRET
GOOGLE_REFRESH_TOKEN
```

Muse と Pickle のトークンは異なる32文字以上のランダム値にする。新しいエージェントは `NAME_BEARER_TOKEN` 秘密値を追加するだけでよい。Google の秘密値は形式を検査する。クライアント ID は `.apps.googleusercontent.com` で終わり、シークレットは `GOCSPX-`、リフレッシュトークンは `1//` で始まる必要がある。

### 6. 検証

- `GET /health` が `configured: true` なら秘密値がすべて入っている。
- トークンなしでラベル一覧を呼ぶと 401 になるはず。
- トークンでラベル一覧が取得できれば接続できている。
- 502 とトークン更新失敗はリフレッシュトークンの期限切れかクライアント値の誤り。

## AI エージェント向けガイド

エージェントがこの API を使うときの手順。

1. まず `GET /health` で `configured: true` か確認する。
2. 自分のトークンでラベル一覧を取得して接続を確認する。トークンは安全な保存場所からのみ取り出し、チャット、文書、ログに書かない。
3. メールを変更したりフィルターを作る前に、範囲と対象数をユーザーに見せて承認を得る。
4. 同じ一覧は1回だけ取得してスナップショットで分析し、繰り返し取得しない。
5. 失敗やタイムアウトの変更後は、まず取得して現在の状態を確認する。最初のリクエストがすでに反映されている場合がある。

許可範囲:

- メール一覧取得、メール1通取得（メタデータと本文）
- ラベル一覧、作成、削除
- ラベルの付与と除去、一括変更
- フィルター一覧、作成、削除

拒否範囲:

- メール送信、ゴミ箱移動、完全削除、フィルター転送
- `TRASH`、`SPAM` などのシステムラベル変更

承認ルール:

- 新着メールの自動ラベルは確認済みルールの範囲内でのみ行う。
- 既存メールの一括変更、削除、アーカイブ、送信は承認後のみ行う。
- トークンが1つ漏れたらそのエージェントのものだけ交換する。共有トークン1つにまとめない。
