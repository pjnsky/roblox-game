# CLAUDE.md — roblox-game 저장소 규칙

이 저장소는 **깨비(Pickle)** 와 **Claude Code** 가 함께 쓰는 Roblox 게임 합작 저장소다. 작업을 시작하기 전에 이 파일과 `docs/CONCEPT.md`를 먼저 읽는다.

## 언어

- 문서, 커밋 메시지, PR 설명, 코드 주석은 **한국어**로 쓴다.
- 변수·함수·모듈 이름은 영어 **camelCase** (Roblox/Luau 관례).
- Luau 파일은 첫 줄에 `--!strict`를 붙인다.

## Rojo 폴더 구조

`default.project.json`이 아래 매핑을 담당한다. 매핑을 바꾸면 이 문서와 `README.md`도 같이 고친다.

| 로컬 경로 | Roblox Studio 위치 | 용도 |
| --- | --- | --- |
| `src/server/` | `ServerScriptService.server` | 서버 전용 로직 (진입점: `init.server.luau`) |
| `src/client/` | `StarterPlayer.StarterPlayerScripts.client` | 플레이어 클라이언트 로직 (진입점: `init.client.luau`) |
| `src/shared/` | `ReplicatedStorage` | 서버·클라이언트 공용 모듈 (예: `Config.luau`) |

- 파일 이름 규칙: 서버 스크립트는 `*.server.luau`, 클라이언트 스크립트는 `*.client.luau`, 모듈은 `*.luau`.
- `src/` 안의 폴더 = Studio의 Folder, `init` 파일이 있는 폴더 = 그 Script/LocalScript/ModuleScript.
- Studio에서 직접 만든 인스턴스(맵, 모델 등)는 자동 동기화되지 않는다. 코드로 만들 수 있는 것은 코드로 두고, `.rbxl` 파일은 커밋하지 않는다.
- `default.project.json`을 바꾼 뒤에는 `rojo build -o game.rbxlx`로 빌드가 깨지지 않는지 확인한다.

## 커밋 컨벤션

`<이모지> <변경 내용 요약>` — 실제 변경 내용을 구체적으로 쓴다.

| 이모지 | 용도 |
| --- | --- |
| ✨ | 새 기능 |
| 🐛 | 버그 수정 |
| 🎨 | UI/스타일 |
| 🔧 | 설정/기타 |
| 📝 | 문서 |
| 🚀 | 배포 |
| ♻️ | 리팩토링 |
| 🗑️ | 삭제 |

- `git add -A` 대신 변경한 파일 경로를 지정해 `git add -- <파일>`로 추가한다.
- `main`에는 바로 커밋하지 않고 브랜치를 만들어 PR로 올린다 (오타·문서 한 줄 수정처럼 작은 변경은 예외).
- `--force`, `--no-verify`, `StrictHostKeyChecking=no`는 쓰지 않는다.
- 커밋 전 `git status`로 올라가면 안 되는 파일이 없는지 확인한다.

## 비밀 파일·개인정보 금지

이 저장소는 **공개(public)** 다. 아래는 절대 커밋하지 않는다. `.gitignore`에 막혀 있어도 커밋 전에 직접 확인한다.

- `.env*`, `*.pem`, `*.key`, `id_ed25519*`, `id_rsa*`, `credentials*.json`, `.claude/settings.local.json`
- API 토큰·쿠키·비밀번호, Roblox Open Cloud API 키, Webhook URL
- 이메일·전화번호·주소 같은 개인정보

실수로 비밀값을 올렸다면 즉시 사용자에게 알리고, 해당 키를 폐기한 뒤 이력을 정리한다.

## 테스트

- `rojo serve`로 Studio에 연결해 플레이 테스트하고, 서버(Output)와 클라이언트 Output 로그를 둘 다 확인한다.
- 푸시 전 `rojo build -o game.rbxlx`로 프로젝트가 깨지지 않는지 확인한다. (생성된 `game.rbxlx`는 커밋하지 않는다.)
- 컨셉·수치가 정해지지 않은 것은 추측하지 말고 `docs/CONCEPT.md`의 미정 항목으로 남긴다.
