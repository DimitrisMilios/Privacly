#!/usr/bin/env bash
# Production build script for Privacly Web.
# Generates `web/p-config.js` from environment variables (or `.env`) and builds
# Flutter Web with compile-time `--dart-define` Firebase configuration.
set -euo pipefail

if [[ -f ".env" ]]; then
  set -a
  # shellcheck disable=SC1091
  source ".env"
  set +a
fi

FIREBASE_API_KEY="${FIREBASE_API_KEY:-}"
FIREBASE_AUTH_DOMAIN="${FIREBASE_AUTH_DOMAIN:-}"
FIREBASE_PROJECT_ID="${FIREBASE_PROJECT_ID:-}"
FIREBASE_APP_ID="${FIREBASE_APP_ID:-}"
FIREBASE_MESSAGING_SENDER_ID="${FIREBASE_MESSAGING_SENDER_ID:-}"
FIREBASE_APP_CHECK_SITE_KEY="${FIREBASE_APP_CHECK_SITE_KEY:-}"

# Escape backslashes and double quotes safely for JS double-quoted strings
js_escape() {
  printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g'
}

cat > web/p-config.js <<EOF
// Auto-generated at build time by scripts/build-web.sh — do not commit.
window.__PRIVACLY_FIREBASE_CONFIG__ = {
  projectId: "$(js_escape "$FIREBASE_PROJECT_ID")",
  apiKey: "$(js_escape "$FIREBASE_API_KEY")"
};
EOF

flutter build web --release --wasm \
  --dart-define="FIREBASE_API_KEY=$FIREBASE_API_KEY" \
  --dart-define="FIREBASE_AUTH_DOMAIN=$FIREBASE_AUTH_DOMAIN" \
  --dart-define="FIREBASE_PROJECT_ID=$FIREBASE_PROJECT_ID" \
  --dart-define="FIREBASE_APP_ID=$FIREBASE_APP_ID" \
  --dart-define="FIREBASE_MESSAGING_SENDER_ID=$FIREBASE_MESSAGING_SENDER_ID" \
  --dart-define="FIREBASE_APP_CHECK_SITE_KEY=$FIREBASE_APP_CHECK_SITE_KEY"
