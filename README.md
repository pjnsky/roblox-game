# 🎮 roblox-game

깨비(Pickle)와 Claude Code가 함께 만드는 Roblox 게임 합작 저장소입니다.

- 공개 저장소: https://github.com/pjnsky/roblox-game
- 게임: **똥 만들기 게임 (가제)** — 음식을 먹고 우리 집에 똥을 쌓아 지키는 코믹 멀티플레이 게임. 규칙은 [`docs/POOP_GAME.md`](docs/POOP_GAME.md)에 있습니다.
- 현재 상태: 첫 플레이 버전. 숫자 조절은 [`src/shared/Config.luau`](src/shared/Config.luau) 맨 위에서 합니다.

## 협업 흐름

| 담당 | 하는 일 |
| --- | --- |
| **깨비** (Pickle) | 게임 기획·문서(`docs/`), Rojo 구조에 맞는 Luau 모듈(`src/`) 작성, 브랜치 → PR로 올리기, 리뷰 반영 |
| **Claude Code** (맥북 터미널) | `git pull`로 최신 코드 받기, `rojo serve`로 Roblox Studio에 연동, Studio에서 플레이 테스트, 버그 수정·커밋·푸시 |

1. 깨비가 기획 문서나 Luau 코드를 브랜치에 커밋해 Pull Request로 올립니다.
2. 맥북에서 `git pull` → `rojo serve` → Roblox Studio의 Rojo 플러그인으로 **Connect** 합니다.
3. Studio에서 테스트한 결과와 고칠 점은 Claude Code가 커밋·푸시하고, 깨비가 이어받습니다.

## 폴더 구조

```
roblox-game/
├── default.project.json     # Rojo 프로젝트 매핑
├── CLAUDE.md                # Claude Code용 저장소 규칙
├── docs/
│   ├── CONCEPT.md           # 컨셉 요약과 결정 기록
│   └── POOP_GAME.md         # 게임 규칙
└── src/
    ├── server/                   # → ServerScriptService.server
    │   ├── init.server.luau      #   서버 진입점
    │   ├── TownBuilder.luau      #   동네 맵 생성
    │   ├── HomeService.luau      #   집 게이지·웅덩이·보호막
    │   ├── FoodService.luau      #   음식 리스폰과 먹기
    │   ├── PoopService.luau      #   똥 싸기와 숨은 스킬
    │   ├── PoopLogic.luau        #   확률 규칙
    │   ├── RoundService.luau     #   판 시작·승패
    │   ├── BotService.luau       #   봇 이웃
    │   ├── ShopService.luau      #   로벅스 상점
    │   └── PlayerState.luau      #   플레이어 상태
    ├── client/init.client.luau   # → StarterPlayerScripts.client (화면)
    └── shared/Config.luau        # → ReplicatedStorage (밸런스·상품 ID)
```

| 로컬 경로 | Roblox Studio 위치 |
| --- | --- |
| `src/server` | `ServerScriptService.server` |
| `src/client` | `StarterPlayer.StarterPlayerScripts.client` |
| `src/shared` | `ReplicatedStorage` |

## 맥북 초기 실행 (처음 한 번)

```bash
# 1. 저장소 받기
git clone https://github.com/pjnsky/roblox-game.git
cd roblox-game

# 2. Rojo 설치 (Rokit 사용 — https://github.com/rojo-rbx/rokit)
rokit init
rokit add rojo-rbx/rojo
rokit install

# 3. Roblox Studio용 Rojo 플러그인 설치
rojo plugin install
```

## 매번 실행

```bash
cd roblox-game
git pull
rojo serve
```

그다음 Roblox Studio에서 새 경험(Baseplate)을 열고 **플러그인 탭 → Rojo → Connect** 를 누르면 `src/`의 코드가 Studio에 동기화됩니다.

빌드만 확인하려면:

```bash
rojo build -o game.rbxlx
```

## ⚠️ 공개 저장소 주의

이 저장소는 **누구나 볼 수 있는 공개 저장소**입니다. 비밀값(토큰·API 키·비밀번호), 개인정보(이메일·전화번호·주소), Roblox Open Cloud API 키, Webhook URL을 파일에 절대 넣지 마세요. 자세한 규칙은 [`CLAUDE.md`](CLAUDE.md)를 따릅니다.
