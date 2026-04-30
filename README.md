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
npm run release
```

내부적으로 `npm run build:sea`(Node 24 SEA로 단일 실행 파일 생성) → `bash scripts/package-macos-release.sh`(zip 묶음 생성)을 차례로 수행합니다.

첫 빌드 시 `.node-cache/`에 공식 Node v24.15.0 macOS 바이너리(arch별 약 50MB)가 자동 다운로드됩니다. 두 번째 빌드부터는 캐시를 재사용합니다.

산출물:
- `dist/send-appsync-feed` — 단일 실행 파일 (약 119MB)
- `releases/vaon-appsync-feed-macos-YYYYMMDD-HHMMSS.zip` — 배포용 zip (약 38MB)

zip 안에 들어가는 파일:
- `send-appsync-feed` (실행 파일)
- `send-appsync-feed.command` (실행 래퍼)
- `quick-start.command` (보안 속성 정리 + 실행 가이드)
- `README-USER.txt`

빌드만 하려면 `npm run build:sea` (현재 아키텍처) / `npm run build:sea:x64` / `npm run build:sea:arm64`.

### 사용자 실행

```bash
cd 압축해제한_폴더
xattr -dr com.apple.quarantine .
chmod +x send-appsync-feed send-appsync-feed.command quick-start.command
./quick-start.command
```

## 전송 선택지

1. 장중 시황
2. 목표주가 상향 하향 리포트
3. 오늘의 인뎁스 리포트
4. 공시
5. 장마감 시황

## 생성되는 변수

- `id`: `uuidv6()`
- `createdAt`: `YYYY-MM-DDTHH:mm:ss.SSSZ`
- `messageId`: `YYYYMMDDHHMMSS`
