@echo off
chcp 65001 >nul
cd /d %~dp0
echo == Gmail 중계 API 설치 ==
where npx >nul 2>nul
if errorlevel 1 (
  echo Node.js가 필요합니다. https://nodejs.org 에서 설치한 뒤 다시 실행하세요.
  pause
  exit /b 1
)
call npx --yes wrangler@latest whoami >nul 2>nul || call npx --yes wrangler@latest login
call npx --yes wrangler@latest deploy
for %%S in (MUSE_BEARER_TOKEN PICKLE_BEARER_TOKEN GOOGLE_CLIENT_ID GOOGLE_CLIENT_SECRET GOOGLE_REFRESH_TOKEN) do (
  echo - %%S
  call npx --yes wrangler@latest secret put %%S
)
echo 설치 끝. health 주소에서 configured: true를 확인하세요.
pause
