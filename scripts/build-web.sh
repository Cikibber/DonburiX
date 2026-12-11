#!/usr/bin/env bash
# Build Flutter Web release yang siap di-deploy, dengan CSP.
#   KDS_PIN=4826 BASE_HREF=/DonburiX/ ./scripts/build-web.sh
#   APP_ENV=demo    data lokal, tanpa Firebase (situs publik GitHub Pages).
#   APP_ENV=staging Firebase donburix-staging (pita STAGING).
#   APP_ENV=production Firebase ricebowltracker (data penjualan asli).
# CSP disuntik di sini, bukan di web/index.html, karena `flutter run` (debug)
# membutuhkan inline script dan WebSocket yang diblokir kebijakan ini.
set -euo pipefail

: "${KDS_PIN:?Set KDS_PIN, tanpa PIN layar dapur selalu terkunci}"
BASE_HREF="${BASE_HREF:-/}"
export MSYS_NO_PATHCONV=1 # Git Bash Windows: jangan ubah /DonburiX/ jadi path lokal.

cd "$(dirname "$0")/../apps/mobile"

# Build Firebase butuh Firestore, Auth, dan popup Google; demo tetap tertutup.
# Wajib eksplisit: build tanpa APP_ENV dulu berarti demo, sekarang produksi.
case "${APP_ENV:-}" in
  demo) PROJECT="" ;;
  staging) PROJECT="donburix-staging" ;;
  production) PROJECT="ricebowltracker" ;;
  *) echo "[build-web] Set APP_ENV=demo|staging|production" >&2; exit 1 ;;
esac
# --no-web-resources-cdn: CanvasKit disajikan sendiri, bukan skrip pihak ketiga.
flutter build web --release --no-web-resources-cdn \
  --base-href "$BASE_HREF" --dart-define=KDS_PIN="$KDS_PIN" \
  --dart-define=APP_ENV="${APP_ENV/production/}"

FB_CONNECT=""; FB_SCRIPT=""; FB_FRAME="'none'"
if [ -n "$PROJECT" ]; then
  FB_CONNECT=" https://firestore.googleapis.com https://identitytoolkit.googleapis.com https://securetoken.googleapis.com https://www.googleapis.com https://www.gstatic.com"
  FB_SCRIPT=" https://apis.google.com https://www.gstatic.com"
  FB_FRAME="https://$PROJECT.firebaseapp.com https://accounts.google.com"
fi

CSP="default-src 'self'; script-src 'self' 'wasm-unsafe-eval'$FB_SCRIPT; style-src 'self' 'unsafe-inline'; img-src 'self' data: blob: https://lh3.googleusercontent.com; font-src 'self' https://fonts.gstatic.com; connect-src 'self' https://fonts.gstatic.com$FB_CONNECT; frame-src $FB_FRAME; worker-src 'self' blob:; object-src 'none'; base-uri 'self'; form-action 'none'"

sed -i "s|<meta charset=\"UTF-8\">|<meta charset=\"UTF-8\">\n  <meta http-equiv=\"Content-Security-Policy\" content=\"$CSP\">\n  <meta name=\"referrer\" content=\"no-referrer\">|" build/web/index.html
grep -q 'Content-Security-Policy' build/web/index.html

echo "[build-web] OK: apps/mobile/build/web (base href $BASE_HREF, env ${APP_ENV:-production})"
