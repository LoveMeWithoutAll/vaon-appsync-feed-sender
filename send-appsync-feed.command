#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
SEA_APP="${SCRIPT_DIR}/dist/send-appsync-feed"

if [ -x "${SEA_APP}" ]; then
  exec "${SEA_APP}" "$@"
fi

echo "single executable이 없습니다. 먼저 'npm run build:sea'를 실행한 뒤 사용하세요." >&2
echo "또는 개발용 실행: node scripts/send-appsync-feed.cjs" >&2
exit 1
