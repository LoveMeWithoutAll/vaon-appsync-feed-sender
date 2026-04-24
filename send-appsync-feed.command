#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR"

ENDPOINT='https://vhgvnaipubhgpjzstp63nbbbie.appsync-api.ap-northeast-2.amazonaws.com/graphql'
IDENTITY_POOL_ID='ap-northeast-2:8e12a81b-45f6-49a1-aafb-4dd3e625c924'
DEVELOPER_LOGIN='vaon-appsync-dispatcher=vaon-feeds-v1-appsync-dispatcher'
EPIC_USERNAME='epic-appsync-dispatcher'
REGION='ap-northeast-2'
QUERY_FILE="$SCRIPT_DIR/templates/query.txt"
MARKET_MID_DATA_FILE="$SCRIPT_DIR/templates/market-mid-data.json"
WEEKLY_CONSUMER_DATA_FILE="$SCRIPT_DIR/templates/weekly-consumer-insights-data.json"

usage() {
  cat <<'EOF'
Usage: ./send-appsync-feed.command --choice <1|2> [options]

Options:
  -c, --choice <1|2>    Request body choice
      --profile <name>  AWS CLI profile name
      --region <name>   AWS region. Default: ap-northeast-2
      --dry-run         Print generated request without sending it
  -h, --help            Show this help

선택지:
1. 장중 시황
2. 주간 소비자 인사이트
EOF
}

if ! command -v aws >/dev/null 2>&1; then
  echo "AWS CLI가 필요합니다."
  exit 1
fi

if ! command -v curl >/dev/null 2>&1; then
  echo "curl이 필요합니다."
  exit 1
fi

if ! command -v python3 >/dev/null 2>&1; then
  echo "python3가 필요합니다. (payload JSON 구성용)"
  exit 1
fi

parse_choice() {
  local choice_value="$1"
  case "$choice_value" in
    1)
      CHOICE_LABEL='장중 시황'
      FEED_TYPE='MARKET_MID'
      TITLE='코스피 5,173선 급락… 반도체 3.3%↓·제약바이오 5.46%↓, 외국인 2.3조 이탈  '
      TITLE_PREFIX='3월 31일 test 12시 장중'
      DATA_FILE="$MARKET_MID_DATA_FILE"
      ;;
    2)
      CHOICE_LABEL='주간 소비자 인사이트'
      FEED_TYPE='WEEKLY_CONSUMER_INSIGHTS'
      TITLE='2025년 12월 3주차'
      TITLE_PREFIX='epic Weekly Consumer Insights test'
      DATA_FILE="$WEEKLY_CONSUMER_DATA_FILE"
      ;;
    *)
      echo "Invalid choice \"$choice_value\"."
      usage
      exit 1
      ;;
  esac
}

create_uuid_v6() {
  python3 - <<'PY'
import uuid
if hasattr(uuid, "uuid6"):
    print(uuid.uuid6())
else:
    print(uuid.uuid1())
PY
}

create_created_at() {
  local milliseconds
  milliseconds="$(date -u +%N | cut -c1-3)"
  echo "$(date -u +%Y-%m-%dT%H:%M:%S).${milliseconds}Z"
}

create_message_id() {
  date -u +%Y%m%d%H%M%S
}

PROFILE=""
DRY_RUN=0
CHOICE=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    -c|--choice)
      CHOICE="${2:-}"
      shift 2
      ;;
    --profile)
      PROFILE="${2:-}"
      shift 2
      ;;
    --region)
      REGION="${2:-$REGION}"
      shift 2
      ;;
    --dry-run)
      DRY_RUN=1
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $1"
      usage
      exit 1
      ;;
  esac
done

if [[ -z "$CHOICE" ]]; then
  echo "요청 본문 선택지를 입력하세요."
  echo "1. 장중 시황"
  echo "2. 주간 소비자 인사이트"
  read -r CHOICE
  if [[ -z "$CHOICE" ]]; then
    echo "선택지가 비어 있습니다."
    exit 1
  fi
fi

parse_choice "$CHOICE"

if [[ ! -r "$DATA_FILE" ]]; then
  echo "Data template not found: $DATA_FILE"
  exit 1
fi

ID="$(create_uuid_v6)"
CREATED_AT="$(create_created_at)"
MESSAGE_ID="$(create_message_id)"

PAYLOAD=$(python3 - "$ID" "$FEED_TYPE" "$TITLE" "$TITLE_PREFIX" "$CREATED_AT" "$MESSAGE_ID" "$DATA_FILE" "$QUERY_FILE" <<'PY'
import json
import sys

id_value = sys.argv[1]
feed_type = sys.argv[2]
title = sys.argv[3]
title_prefix = sys.argv[4]
created_at = sys.argv[5]
message_id = sys.argv[6]
data_file = sys.argv[7]
query_file = sys.argv[8]

with open(data_file, "r", encoding="utf-8") as f:
    data_object = json.load(f)

with open(query_file, "r", encoding="utf-8") as f:
    query = f.read().strip()

payload = {
    "query": query,
    "variables": {
        "id": id_value,
        "feedType": feed_type,
        "title": title,
        "titlePrefix": title_prefix,
        "data": json.dumps(data_object, ensure_ascii=False),
        "createdAt": created_at,
        "messageId": message_id,
    },
}

print(json.dumps(payload, ensure_ascii=False))
PY
)

if [[ "$DRY_RUN" -eq 1 ]]; then
  echo "{"
  echo "  \"dryRun\": true,"
  echo "  \"endpoint\": \"$ENDPOINT\","
  echo "  \"choice\": { \"value\": \"$CHOICE\", \"label\": \"$CHOICE_LABEL\" },"
  echo "  \"generated\": {"
  echo "    \"id\": \"$ID\","
  echo "    \"createdAt\": \"$CREATED_AT\","
  echo "    \"messageId\": \"$MESSAGE_ID\""
  echo "  },"
  echo "  \"headers\": {"
  echo "    \"Content-Type\": \"application/json\","
  echo "    \"Authorization\": \"Bearer <token>\","
  echo "    \"IdentityId\": \"<identityId>\","
  echo "    \"X-Aicel-Epic-Username\": \"$EPIC_USERNAME\""
  echo "  },"
  echo "  \"payload\": $PAYLOAD"
  echo "}"
  exit 0
fi

aws_args=(--region "$REGION" cognito-identity get-open-id-token-for-developer-identity --identity-pool-id "$IDENTITY_POOL_ID" --logins "$DEVELOPER_LOGIN")
if [[ -n "$PROFILE" ]]; then
  aws_args=(--profile "$PROFILE" "${aws_args[@]}")
fi

echo "AWS CLI로 Cognito OpenID token과 IdentityId를 조회합니다..."
TOKEN="$(aws "${aws_args[@]}" --query Token --output text)"
IDENTITY_ID="$(aws "${aws_args[@]}" --query IdentityId --output text)"

echo "AppSync로 ${CHOICE_LABEL} feed mutation을 전송합니다..."
RAW_RESPONSE=$(curl -sS -X POST "$ENDPOINT" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "IdentityId: ${IDENTITY_ID}" \
  -H "X-Aicel-Epic-Username: ${EPIC_USERNAME}" \
  -d "$PAYLOAD" \
  -w "\n%{http_code}")

HTTP_STATUS=$(printf '%s' "$RAW_RESPONSE" | tail -n 1)
RESPONSE_BODY=$(printf '%s' "$RAW_RESPONSE" | sed '$d')

cat <<EOF_OUT
{
  "ok": $([[ "$HTTP_STATUS" == "200" ]] && echo true || echo false),
  "status": $HTTP_STATUS,
  "choice": "$CHOICE_LABEL",
  "id": "$ID",
  "createdAt": "$CREATED_AT",
  "messageId": "$MESSAGE_ID",
  "identityId": "$IDENTITY_ID",
  "response": $RESPONSE_BODY
}
EOF_OUT
