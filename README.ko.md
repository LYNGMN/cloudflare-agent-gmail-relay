[한국어](README.ko.md) | [English](README.en.md) | [日本語](README.ja.md) | [中文](README.zh.md)

준비물: [Cloudflare](https://dash.cloudflare.com/sign-up) 무료 계정, Google 계정, Node.js


# Gmail 중계 API 원클릭 설치

AI 에이전트들이 쓰는 좁은 범위의 Gmail 중계 API다. 메일 조회, 라벨, 필터만 허용하고 발송, 휴지통, 영구 삭제는 막는다. 토큰은 에이전트별로 따로 둔다.

## 쉬운 설치 방법

1. 압축을 푼다.
2. 맥은 `install.command`, 윈도우는 `install.bat`를 두 번 누른다. 맥에서 처음 한 번은 오른쪽 클릭 → 열기를 눌러야 할 수 있다.
3. Cloudflare 로그인 창이 뜨면 로그인하고 허용한다.
4. 계정 표에서 배포할 계정 번호를 입력한다.
5. Google 비밀값 세 개를 차례로 붙여넣는다. 입력하면 별표가 글자 수만큼 보인다.
6. 끝에 `configured: true`가 나오면 끝이다.

에이전트 토큰은 자동으로 만들어 키체인에 저장한다. 다시 실행하면 키체인에 있던 토큰을 그대로 쓴다.

## 상세 설치 방법

### 1. Google 프로젝트와 Gmail API

1. [프로젝트 만들기](https://console.cloud.google.com/projectcreate)에서 프로젝트를 만든다.
2. [Gmail API](https://console.cloud.google.com/apis/library/gmail.googleapis.com)를 켠다.

### 2. OAuth 클라이언트 만들기

1. [사용자 인증 정보](https://console.cloud.google.com/apis/credentials)에서 사용자 인증 정보 만들기를 시작한다.
2. API는 Gmail API, 데이터는 사용자 데이터를 고른다.
3. 앱 이름에는 Gmail 같은 Google 제품명을 넣으면 안 된다. 예: `My Agent Mail`.
4. 애플리케이션 유형은 웹 애플리케이션을 고른다.
5. 승인된 리디렉션 URI에 아래를 넣는다.

```text
https://developers.google.com/oauthplayground
```

6. 만들기를 누르고 클라이언트 ID와 비밀값을 복사해 둔다.

### 3. 테스트 사용자 추가

1. [OAuth 동의 화면](https://console.cloud.google.com/auth/overview)에서 대상(Audience)을 연다.
2. 테스트 사용자에 본인 Gmail을 추가한다. 안 넣으면 403 access_denied가 뜬다.

### 4. 갱신 토큰 받기

1. [OAuth Playground](https://developers.google.com/oauthplayground) 오른쪽 위 톱니바퀴에서 Use your own OAuth credentials를 켜고 클라이언트 ID와 비밀값을 넣는다.
2. 아래 두 권한을 넣고 Authorize APIs를 누른다.

```text
https://www.googleapis.com/auth/gmail.modify
https://www.googleapis.com/auth/gmail.settings.basic
```

3. 본인 계정으로 로그인하고 두 권한 모두 체크한 뒤 계속을 누른다.
4. Exchange authorization code for tokens를 눌러 Refresh token을 받는다.

동의 화면이 테스트 상태이면 갱신 토큰이 며칠 뒤 만료될 수 있다. 그때는 이 단계만 다시 해 `GOOGLE_REFRESH_TOKEN`을 교체한다.

### 5. 배포와 비밀값

터미널에서 한 줄이면 된다.

```bash
./install.sh
```

비밀값은 다섯 개다.

```text
MUSE_BEARER_TOKEN
PICKLE_BEARER_TOKEN
GOOGLE_CLIENT_ID
GOOGLE_CLIENT_SECRET
GOOGLE_REFRESH_TOKEN
```

뮤즈와 피클 토큰은 서로 다른 값으로, 32자 이상 무작위로 만든다. 새 에이전트는 `이름_BEARER_TOKEN` 비밀값만 추가하면 된다. Google 비밀값은 형식을 검사한다. 클라이언트 ID는 `.apps.googleusercontent.com`으로 끝나야 하고, 비밀값은 `GOCSPX-`, 갱신 토큰은 `1//`로 시작해야 한다.

### 6. 검증

- `GET /health`가 `configured: true`면 비밀값이 다 들어간 것이다.
- 토큰 없이 라벨 목록을 부르면 401이어야 한다.
- 토큰으로 라벨 목록이 조회되면 연결이 된 것이다.
- 502와 토큰 갱신 실패는 갱신 토큰 만료나 클라이언트 값 오류다.

## AI 에이전트용 안내

에이전트가 이 API를 쓸 때 따를 절차다.

1. 먼저 `GET /health`로 `configured: true`인지 확인한다.
2. 자기 토큰으로 라벨 목록을 조회해 연결을 확인한다. 토큰은 보안 저장소에서만 꺼내고 채팅, 문서, 로그에 적지 않는다.
3. 메일을 바꾸거나 필터를 만들기 전에 범위와 대상 수를 사용자에게 보여 주고 승인을 받는다.
4. 같은 목록은 한 번만 조회해 스냅샷으로 분석하고 반복 조회하지 않는다.
5. 실패하거나 시간이 초과된 변경 뒤에는 먼저 조회로 현재 상태를 확인한다. 첫 요청이 이미 반영됐을 수 있다.

허용 범위:

- 메일 목록 조회, 메일 한 통 조회(메타데이터와 본문)
- 라벨 목록 조회, 라벨 생성, 라벨 삭제
- 메일에 라벨 붙이기와 떼기, 일괄 변경
- 필터 목록 조회, 필터 생성, 필터 삭제

거부 범위:

- 메일 발송, 휴지통 이동, 영구 삭제, 필터 전달
- `TRASH`, `SPAM` 같은 시스템 라벨 변경

승인 규칙:

- 새 메일 자동 라벨은 확인된 규칙 안에서만 한다.
- 기존 메일 대량 변경, 삭제, 보관, 발송은 승인 후에만 한다.
- 토큰 하나가 새면 그 에이전트 것만 교체한다. 공용 토큰 하나로 합치지 않는다.
