# Vaon AppSync Feed Sender

AWS CLI로 Cognito developer identity 토큰을 조회한 뒤, 선택한 GraphQL `createFeed` mutation을 AppSync로 POST합니다.

## 준비

이 도구는 단일 실행 파일 실행만으로 동작합니다.

필요한 것은 아래 도구와 인증 정보입니다.

- AWS CLI
- curl

추가 실행 환경(`node`, `npm`, `python`)은 필요하지 않습니다.

## 실행

macOS에서 바로 실행:

```bash
cd ~/dev/aicel/vaon-appsync-feed-sender
chmod +x ./send-appsync-feed.command   # 최초 1회만
./send-appsync-feed.command --help
./send-appsync-feed.command --choice 1
./send-appsync-feed.command --choice 1 --dry-run
./send-appsync-feed.command --choice 2 --dry-run
```

## 선택지

1. 장중 시황
2. 주간 소비자 인사이트

## 생성 변수 형식

- `createdAt`: `2026-04-07T15:04:17.200Z` 형식의 ISO UTC timestamp
- `messageId`: `20260406900595` 형식의 14자리 문자열 (`YYYYMMDDHHMMSS`)
