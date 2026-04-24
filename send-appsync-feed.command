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

if ! command -v cat >/dev/null 2>&1; then
  echo "cat이 필요합니다."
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
  rand_hex() {
    local len="$1"
    if command -v od >/dev/null 2>&1; then
      local bytes=$(( (len + 1) / 2 ))
      od -An -N "$bytes" -tx1 /dev/urandom | tr -d ' \n' | cut -c1-"$len"
    else
      local i
      local out=''
      for ((i = 0; i < len; i += 1)); do
        local nibble=$((RANDOM % 16))
        out+=$(printf '%x' "$nibble")
      done
      printf '%s' "$out"
    fi
  }

  local ts_hex seg1 seg2 seg3 seg4 seg5
  ts_hex="$(printf '%012x' "$(date +%s)")"
  seg1="${ts_hex:0:8}"
  seg2="${ts_hex:8:4}"
  seg3="6${ts_hex:12:3}"
  seg4="$(rand_hex 4)"
  seg5="$(rand_hex 12)"

  if [[ -z "$seg4" || -z "$seg5" ]]; then
    seg4="$(rand_hex 4)"
    seg5="$(rand_hex 12)"
  fi

  if [[ ${#seg4} -ne 4 || ${#seg5} -ne 12 ]]; then
    seg4="$(printf '%04x' "$((RANDOM * RANDOM + RANDOM))")"
    seg5="$(printf '%012x' "$((RANDOM * RANDOM + RANDOM))")"
  fi

  if [[ ${#seg3} -ne 4 ]]; then
    seg3="6000"
  fi

  if [[ ${#seg1} -ne 8 || ${#seg2} -ne 4 ]]; then
    seg1="$(printf '%08x' "$RANDOM$RANDOM")"
    seg2="$(printf '%04x' "$RANDOM")"
  fi

  echo "${seg1}-${seg2}-${seg3}-${seg4}-${seg5}"
}

create_created_at() {
  local milliseconds
  milliseconds="$(date -u +%N | cut -c1-3)"
  echo "$(date -u +%Y-%m-%dT%H:%M:%S).${milliseconds}Z"
}

create_message_id() {
  date -u +%Y%m%d%H%M%S
}

json_escape() {
  local text="$1"
  text="${text//\\/\\\\}"
  text="${text//\"/\\\"}"
  text="${text//$'\b'/\\b}"
  text="${text//$'\f'/\\f}"
  text="${text//$'\n'/\\n}"
  text="${text//$'\r'/}"
  text="${text//$'\t'/\\t}"
  printf '%s' "$text"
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
RAW_QUERY="$(cat "$QUERY_FILE")"
RAW_DATA="$(cat "$DATA_FILE")"
QUERY="$(json_escape "$RAW_QUERY")"
TITLE_ESC="$(json_escape "$TITLE")"
TITLE_PREFIX_ESC="$(json_escape "$TITLE_PREFIX")"
DATA_ESC="$(json_escape "$RAW_DATA")"

PAYLOAD=$(printf '%s' \
  "{\"query\":\"$QUERY\",\"variables\":{\"id\":\"$ID\",\"feedType\":\"$FEED_TYPE\",\"title\":\"$TITLE_ESC\",\"titlePrefix\":\"$TITLE_PREFIX_ESC\",\"data\":\"$DATA_ESC\",\"createdAt\":\"$CREATED_AT\",\"messageId\":\"$MESSAGE_ID\"}}")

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
