#!/usr/bin/env bash
# Gmail 중계 API 원클릭 설치
# 사용법: ./install.sh
# Cloudflare 로그인과 비밀값 입력만 하면 배포까지 끝난다.
set -euo pipefail
cd "$(dirname "$0")"

echo "== Gmail 중계 API 설치 =="
echo "준비물: Google 클라이언트 ID, 비밀값, 갱신 토큰"
echo "아직 없으면 README.md의 Google 설정 단계를 먼저 하세요."
echo

if ! command -v npx >/dev/null 2>&1; then
  echo "Node.js가 필요합니다. https://nodejs.org 에서 설치하세요."
  exit 1
fi

echo "1. Cloudflare 로그인 확인"
npx --yes wrangler@latest whoami >/dev/null 2>&1 || npx --yes wrangler@latest login

echo "2. Worker 배포"
npx --yes wrangler@latest deploy

echo "3. 비밀값 입력 (입력값은 화면에 보이지 않습니다)"
for name in MUSE_BEARER_TOKEN PICKLE_BEARER_TOKEN GOOGLE_CLIENT_ID GOOGLE_CLIENT_SECRET GOOGLE_REFRESH_TOKEN; do
  echo "- $name"
  npx --yes wrangler@latest secret put "$name"
done

echo
echo "설치 끝. 아래 주소에서 configured: true가 나오는지 확인하세요."
echo "https://gmail-api.<본인-서브도메인>.workers.dev/health"
