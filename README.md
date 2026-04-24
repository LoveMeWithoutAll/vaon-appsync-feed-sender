# Vaon AppSync Feed Sender

AWS CLI의 Cognito CLI 명령으로 `Token`/`IdentityId`를 조회한 뒤,
선택한 feed `mutation` 요청을 AppSync GraphQL 엔드포인트로 전송합니다.

## 요구 사항

- Node.js 20+
- AWS CLI

## 실행(개발 모드)

```bash
cd ~/dev/aicel/vaon-appsync-feed-sender
npm install
npm run send -- --choice 1
npm run send -- --choice 2 --dry-run
npm run dry-run -- --choice 1
node scripts/send-appsync-feed.cjs --choice 1
```

Node로 직접 실행할 때도 같은 동작을 사용합니다.

## 단일 실행 파일 생성 (single executable)

빌드 스텝(`npm run build:sea`)에서 macOS 전용 단일 실행 파일을 생성합니다.
실행할 때는 Node.js 런타임 설치가 필요 없습니다.

```bash
cd ~/dev/aicel/vaon-appsync-feed-sender
npm install
npm run build:sea
```

생성 결과:
- `dist/send-appsync-feed`

`pkg` 빌드 과정에서 `dist/send-appsync-feed.base`, `dist/send-appsync-feed.blob`가
중간 산출물로 생성될 수 있지만, `build:sea` 스크립트가 종료 시 자동으로 삭제합니다.

실행:

```bash
./dist/send-appsync-feed --choice 1
./send-appsync-feed.command --choice 2 --dry-run
```

실행 후 전송이 성공하면 다음 메시지를 계속 보낼지 여부를 묻습니다.
`y` 또는 Enter는 계속, `n`/`q`/`quit`/`exit`는 종료입니다.

## 선택지

1. 장중 시황
2. 주간 소비자 인사이트

## 생성되는 변수

- `id`: `uuidv6()`
- `createdAt`: `2026-04-07T15:04:17.200Z` 형태의 ISO UTC 문자열
- `messageId`: `YYYYMMDDHHMMSS` 형식 문자열(14자리)
