#!/usr/bin/env bash
# Gmail 중계 API 설치 (맥)
# 에이전트 토큰은 자동으로 만들어 키체인에 저장한다. Google 비밀값만 입력하면 된다.
set -u
cd "$(dirname "$0")" || exit 1

echo "== Gmail 중계 API 설치 =="
echo

if ! command -v npx >/dev/null 2>&1; then
  echo "Node.js가 필요합니다."
  echo "https://nodejs.org 에서 설치한 뒤 이 파일을 다시 실행하세요."
  read -r -p "엔터를 누르면 닫힙니다."
osascript -e 'tell application "Terminal" to close front window' >/dev/null 2>&1 || true
  exit 1
fi

echo "1. Cloudflare 로그인 확인"
if ! npx --yes wrangler@latest whoami >/dev/null 2>&1; then
  npx --yes wrangler@latest login || { echo "로그인에 실패했습니다."; read -r -p "엔터를 누르면 닫힙니다."
osascript -e 'tell application "Terminal" to close front window' >/dev/null 2>&1 || true; exit 1; }
fi

echo "2. Cloudflare 계정 선택"
whoami_out="$(npx --yes wrangler@latest whoami 2>/dev/null)"
printf '%s\n' "$whoami_out"
accounts="$(printf '%s' "$whoami_out" | grep -oE '[0-9a-f]{32}')"
read -r -p "배포할 계정 번호를 입력하세요 (표 순서대로 1번부터): " choice
account_id="$(printf '%s\n' "$accounts" | sed -n "${choice}p")"
if [[ -z "$account_id" ]]; then echo "번호가 잘못됐습니다."; read -r -p "엔터를 누르면 닫힙니다."
osascript -e 'tell application "Terminal" to close front window' >/dev/null 2>&1 || true; exit 1; fi
export CLOUDFLARE_ACCOUNT_ID="$account_id"
echo "3. Worker 배포"
deploy_out="$(npx --yes wrangler@latest deploy 2>&1)" || { echo "$deploy_out"; echo "배포에 실패했습니다."; read -r -p "엔터를 누르면 닫힙니다."
osascript -e 'tell application "Terminal" to close front window' >/dev/null 2>&1 || true; exit 1; }
echo "$deploy_out"
worker_url="$(printf '%s' "$deploy_out" | grep -oE 'https://[a-z0-9.-]+\.workers\.dev' | head -1)"

echo "4. 에이전트 토큰 자동 생성과 키체인 저장"
for name in MUSE_BEARER_TOKEN PICKLE_BEARER_TOKEN; do
  token="$(security find-generic-password -a "$USER" -s "gmail-api-$name" -w 2>/dev/null || true)"
  if [[ -z "$token" ]]; then
    token="$(openssl rand -hex 32)"
    security add-generic-password -a "$USER" -s "gmail-api-$name" -w "$token" -U
    echo "- $name: 새로 만들어 키체인에 저장했어요"
  else
    echo "- $name: 키체인에 있던 토큰을 그대로 써요"
  fi
  printf '%s' "$token" | npx --yes wrangler@latest secret put "$name" >/dev/null || { echo "$name 저장에 실패했습니다."; read -r -p "엔터를 누르면 닫힙니다."
osascript -e 'tell application "Terminal" to close front window' >/dev/null 2>&1 || true; exit 1; }
  unset token
done

echo "5. Google 비밀값 입력"
read_secret() {
  local prompt="$1" value="" char
  printf '%s: ' "$prompt" >&2
  while IFS= read -r -s -n 1 char; do
    if [[ -z "$char" ]]; then echo >&2; break; fi
    if [[ "$char" == $'\177' ]]; then
      if [[ -n "$value" ]]; then value="${value%?}"; printf '\b \b'; fi
    else
      value+="$char"; printf '*' >&2
    fi
  done
  printf '%s' "$value"
}
for pair in "GOOGLE_CLIENT_ID|Google 클라이언트 ID" "GOOGLE_CLIENT_SECRET|Google 클라이언트 비밀값" "GOOGLE_REFRESH_TOKEN|Google 갱신 토큰 (Refresh token)"; do
  name="${pair%%|*}"; label="${pair##*|}"
  value="$(security find-generic-password -a "$USER" -s "gmail-api-$name" -w 2>/dev/null || true)"
  if [[ -n "$value" ]]; then
    read -r -p "- $label: 키체인에 저장된 값이 있어요. 그대로 쓸까요? (y/n) " answer
    if [[ "$answer" != "y" && "$answer" != "Y" ]]; then value=""; fi
  fi
  while [[ -z "$value" ]]; do
    value="$(read_secret "$label 붙여넣기")"
    case "$name" in
      GOOGLE_CLIENT_ID)
        [[ "$value" == *.apps.googleusercontent.com ]] || { echo "  클라이언트 ID 형식이 아니에요. .apps.googleusercontent.com으로 끝나야 해요."; value=""; } ;;
      GOOGLE_CLIENT_SECRET)
        [[ "$value" == GOCSPX-* ]] || { echo "  클라이언트 비밀값 형식이 아니에요. GOCSPX-로 시작해야 해요."; value=""; } ;;
      GOOGLE_REFRESH_TOKEN)
        [[ "$value" == 1//* ]] || { echo "  갱신 토큰 형식이 아니에요. 1//로 시작해야 해요."; value=""; } ;;
    esac
  done
  security add-generic-password -a "$USER" -s "gmail-api-$name" -w "$value" -U
  printf '%s' "$value" | npx --yes wrangler@latest secret put "$name" >/dev/null || { echo "$name 입력에 실패했습니다."; read -r -p "엔터를 누르면 닫힙니다."
osascript -e 'tell application "Terminal" to close front window' >/dev/null 2>&1 || true; exit 1; }
  echo "- $label 저장했어요"
  unset value
done

echo "6. 연결 확인"
sleep 3
health="$(curl -s "$worker_url/health" || true)"
echo "health: $health"

echo
echo "설치 끝. health 주소에서 configured: true가 나오는지 확인하세요."
echo "토큰은 키체인 앱에서 gmail-api-MUSE_BEARER_TOKEN, gmail-api-PICKLE_BEARER_TOKEN으로 찾을 수 있어요."
read -r -p "엔터를 누르면 닫힙니다."
osascript -e 'tell application "Terminal" to close front window' >/dev/null 2>&1 || true
