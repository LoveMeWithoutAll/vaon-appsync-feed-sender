# Vaon AppSync Feed Sender

AWS CLI로 Cognito OpenID token/IdentityId를 받아 AppSync `CreateFeed` mutation을 전송합니다.

## 실행(개발자용)

```bash
cd ~/dev/aicel/vaon-appsync-feed-sender
npm install
npm run send -- --choice 1
npm run send -- --dry-run --choice 1
```

## 배포 바이너리 만들기 + 배포 패키지 생성

```bash
npm run build:sea
./scripts/package-macos-release.sh
```

`releases/` 폴더 아래에 `vaon-appsync-feed-macos-YYYYMMDD-HHMMSS.zip`가 생성됩니다.
압축 해제한 뒤 파일:
- `send-appsync-feed` (실행 파일)
- `send-appsync-feed.command` (실행 래퍼)
- `quick-start.command` (보안 속성 정리 + 실행 가이드)
- `README-USER.txt`

### 사용자 실행

```bash
cd 압축해제한_폴더
xattr -dr com.apple.quarantine .
chmod +x send-appsync-feed send-appsync-feed.command quick-start.command
./quick-start.command
```

## 전송 선택지

1. 장중 시황
2. 주간 소비자 인사이트

## 생성되는 변수

- `id`: `uuidv6()`
- `createdAt`: `YYYY-MM-DDTHH:mm:ss.SSSZ`
- `messageId`: `YYYYMMDDHHMMSS`
