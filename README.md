# Gmail 중계 API 원클릭 설치

AI 에이전트들이 쓰는 좁은 범위의 Gmail 중계 API다. 메일 조회, 라벨, 필터만 허용하고 발송, 휴지통, 영구 삭제는 막는다. 토큰은 에이전트별로 따로 둔다.

## 설치

터미널에서 한 줄이면 된다.

```bash
./install.sh
```

Cloudflare 로그인과 비밀값 다섯 개 입력만 하면 배포까지 끝난다.

```text
MUSE_BEARER_TOKEN
PICKLE_BEARER_TOKEN
GOOGLE_CLIENT_ID
GOOGLE_CLIENT_SECRET
GOOGLE_REFRESH_TOKEN
```

뮤즈와 피클 토큰은 서로 다른 값으로, 32자 이상 무작위로 만든다. 새 에이전트는 `이름_BEARER_TOKEN` 비밀값만 추가하면 된다.

## Google 설정 (처음 한 번만)

1. [프로젝트 만들기](https://console.cloud.google.com/projectcreate)에서 프로젝트를 만들고 [Gmail API](https://console.cloud.google.com/apis/library/gmail.googleapis.com)를 켠다.
2. [사용자 인증 정보](https://console.cloud.google.com/apis/credentials)에서 사용자 인증 정보 만들기를 시작한다. API는 Gmail API, 데이터는 사용자 데이터를 고른다.
3. 앱 이름에는 Gmail 같은 Google 제품명을 넣으면 안 된다. 예: `My Agent Mail`.
4. 애플리케이션 유형은 웹 애플리케이션, 승인된 리디렉션 URI는 아래를 넣는다.

```text
https://developers.google.com/oauthplayground
```

5. [OAuth 동의 화면](https://console.cloud.google.com/auth/overview)의 대상(Audience)에서 테스트 사용자에 본인 Gmail을 추가한다. 안 넣으면 403 access_denied가 뜬다.
6. [OAuth Playground](https://developers.google.com/oauthplayground) 오른쪽 위 톱니바퀴에서 Use your own OAuth credentials를 켜고 클라이언트 ID와 비밀값을 넣는다.
7. 아래 두 권한으로 승인하고 Exchange authorization code for tokens를 눌러 Refresh token을 받는다.

```text
https://www.googleapis.com/auth/gmail.modify
https://www.googleapis.com/auth/gmail.settings.basic
```

동의 화면이 테스트 상태이면 갱신 토큰이 며칠 뒤 만료될 수 있다. 그때는 6~7단계만 다시 해 `GOOGLE_REFRESH_TOKEN`을 교체한다.

## 검증

- `GET /health`가 `configured: true`면 비밀값이 다 들어간 것이다.
- 토큰 없이 라벨 목록을 부르면 401이어야 한다.
- 토큰으로 라벨 목록이 조회되면 연결이 된 것이다.
- 502와 토큰 갱신 실패는 갱신 토큰 만료나 클라이언트 값 오류다.

## 운영 규칙

- 메일을 바꾸거나 필터를 만들기 전에 범위와 대상 수를 사용자에게 보여 주고 승인을 받는다.
- 같은 목록은 한 번만 조회해 스냅샷으로 분석한다.
- 이 API로는 메일을 보내거나 지울 수 없다.
- 토큰 하나가 새면 그 에이전트 것만 교체한다.
