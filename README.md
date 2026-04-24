# Vaon AppSync Feed Sender

AWS CLI로 Cognito developer identity 토큰을 조회한 뒤, 선택한 GraphQL `createFeed` mutation을 AppSync로 POST하는 독립 Node.js 프로젝트입니다.

## 준비

```bash
cd ~/dev/aicel/vaon-appsync-feed-sender
npm install
```

AWS CLI가 설치되어 있고 요청 대상 계정/리전에 접근 가능한 credential이 설정되어 있어야 합니다.

## 실행

대화형 선택:

```bash
npm run send
```

선택지를 인자로 지정:

```bash
npm run send -- --choice 1
npm run send -- --choice 2
```

전송하지 않고 payload만 확인:

```bash
npm run dry-run -- --choice 1
```

AWS profile을 지정해야 하면:

```bash
npm run send -- --profile your-profile --choice 1
```

region은 기본값으로 `ap-northeast-2`를 사용합니다. 다른 region이 필요하면 `--region`을 지정할 수 있습니다.

## 선택지

1. 장중 시황
2. 주간 소비자 인사이트

## 생성 변수 형식

- `createdAt`: `2026-04-07T15:04:17.200Z` 형식의 ISO UTC timestamp
- `messageId`: `20260406900595` 형식의 14자리 문자열 (`YYYYMMDD` + 6자리 unique suffix)
