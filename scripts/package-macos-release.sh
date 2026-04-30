#!/usr/bin/env bash

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
DIST_BIN="${ROOT_DIR}/dist/send-appsync-feed"
DEFAULT_BIN_NAME="send-appsync-feed"
RELEASE_ROOT="${ROOT_DIR}/releases"

if [[ ! -f "${DIST_BIN}" ]]; then
  echo "Error: executable not found: ${DIST_BIN}" >&2
  echo "Run 'npm run build:sea' first." >&2
  exit 1
fi

mkdir -p "${RELEASE_ROOT}"
PKG_NAME="vaon-appsync-feed-macos-$(date +%Y%m%d-%H%M%S)"
PKG_DIR="${RELEASE_ROOT}/${PKG_NAME}"
mkdir -p "${PKG_DIR}"

cp "${DIST_BIN}" "${PKG_DIR}/${DEFAULT_BIN_NAME}"
cat > "${PKG_DIR}/send-appsync-feed.command" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
SEA_APP="${SCRIPT_DIR}/send-appsync-feed"

if [ -x "${SEA_APP}" ]; then
  exec "${SEA_APP}" "$@"
fi

echo "single executable not found." >&2
echo "Ensure send-appsync-feed exists and is executable in this folder." >&2
exit 1
EOF

cat > "${PKG_DIR}/quick-start.command" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "${SCRIPT_DIR}"

xattr -dr com.apple.quarantine . >/dev/null 2>&1 || true
chmod +x send-appsync-feed send-appsync-feed.command quick-start.command >/dev/null 2>&1 || true

echo "quick-start done. next: ./send-appsync-feed --choice 1"
EOF

cat > "${PKG_DIR}/README-USER.txt" <<'EOF'
Vaon AppSync Feed Sender

1) 압축 해제 폴더로 이동
2) 터미널에서 실행:
   bash ./quick-start.command
3) 전송:
   ./send-appsync-feed --choice 1

선택지:
1: 장중 시황
2: 목표주가 상향 하향 리포트
3: 오늘의 인뎁스 리포트
4: 공시
5: 장마감 시황

테스트:
./send-appsync-feed --choice 1 --dry-run
./send-appsync-feed --choice 2 --dry-run
./send-appsync-feed --choice 3 --dry-run
./send-appsync-feed --choice 4 --dry-run
./send-appsync-feed --choice 5 --dry-run
EOF

chmod +x "${PKG_DIR}/${DEFAULT_BIN_NAME}"
chmod +x "${PKG_DIR}/send-appsync-feed.command"
chmod +x "${PKG_DIR}/quick-start.command"

cd "${RELEASE_ROOT}"
zip -r -q "${PKG_NAME}.zip" "${PKG_NAME}"

echo "Created: ${RELEASE_ROOT}/${PKG_NAME}.zip"
