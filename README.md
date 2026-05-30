# TUK (툭)

> AI 에이전트가 너무 조용할 때, 맥북을 툭 치면 진행 상황을 보고하는 물리적 독촉 앱.
>
> *Tap your Mac to nudge your AI coding agent.*

<p align="center">
  <em>[데모 GIF 자리 — 시연 영상 추가 예정]</em>
</p>

---

## 왜?

Claude Code 같은 AI 코딩 에이전트를 쓸 때 이런 적 있으시죠.

1. 터미널을 바라본다
2. 30초 기다린다
3. 여전히 조용하다
4. 「지금 뭐 하고 있어?」 라고 직접 입력한다

결국 반복적으로 에이전트를 독촉하게 됩니다.

**TUK**: 키보드 안 두드리고 **맥북을 한 번 툭** 치면, 활성 터미널에 자동으로 상태 질문 메시지가 입력되고 Enter까지 눌립니다.

## 어떻게 동작하는가

| 단계 | 무엇 |
|---|---|
| 1. 감지 | 내장 마이크의 저주파 임펄스로 충격음 인식 (동적 ambient baseline) |
| 2. 식별 | 현재 포커스된 터미널 앱 탐지 |
| 3. 주입 | 사용자 정의 메시지 + Enter 자동 입력 |
| 4. 피드백 | 메뉴바 깜빡임 + 시스템 알림 + 사운드 |

## 지원 터미널

| 터미널 | 통신 방식 | 필요 권한 |
|---|---|---|
| **[cmux](https://cmux.com)** | Unix socket + JSON | cmux Settings에 socket access `allowAll` 또는 password 인증 |
| **iTerm2** | AppleScript + System Events | 자동화 + 손쉬운 사용 |
| **Terminal.app** | AppleScript | 자동화 |

cmux 사용자에겐 socket 통신이 가장 안정적입니다 — UTF-8(한국어/이모지 포함) 전부 안전.

## 설치

1. [Releases](https://github.com/HamInKyou/tuk/releases) 에서 최신 `TUK.dmg` 다운로드
2. DMG 열고 `TUK.app` 을 `Applications` 폴더로 드래그
3. **첫 실행 시 (중요)** — TUK이 공식 사인되지 않아 Gatekeeper가 차단합니다:
   - `Applications` 폴더의 `TUK.app` 을 **우클릭 → 열기**
   - "확인되지 않은 개발자" 경고가 뜨면 **"열기"** 클릭
   - 이후엔 일반 더블클릭 OK
4. 권한 다이얼로그 허용:
   - **마이크** — 탭 감지
   - **알림** — 피드백
   - **자동화** — Terminal/iTerm2 사용 시

## 설정

메뉴바 우상단 **`hand.tap`** 아이콘 클릭 → **Preferences…**

- **Sensitivity** (15–40 dB) — 낮을수록 더 민감
- **Cooldown** (0.2–3.0초) — 빠른 연타 디바운스
- **Notifications / Sound** 토글
- **Launch at login** — 로그인 시 자동 시작
- **Nudge message** — 보낼 메시지 (예: `"지금 뭐해?"`, `"What's your current status?"`)

## 개발

```bash
git clone https://github.com/HamInKyou/tuk
cd tuk
./scripts/build-app.sh        # 개발 빌드  → build/TUK.app
./scripts/build-release.sh    # 릴리스 DMG → build/TUK.dmg
```

스택: Swift / SwiftUI MenuBarExtra / AVAudioEngine / NSAppleScript / POSIX Unix socket

## 라이센스

[MIT](LICENSE)

---

## English

**TUK** is a macOS menu-bar app that detects when you tap your MacBook chassis (via low-frequency mic impulse) and types a status check into your focused terminal — so you don't have to keep asking your AI coding agent "what are you doing?" by hand.

Supported terminals: [cmux](https://cmux.com) (native unix-socket JSON), iTerm2, Terminal.app.

### Install

1. Download the latest `TUK.dmg` from [Releases](https://github.com/HamInKyou/tuk/releases)
2. Drag `TUK.app` to `Applications`
3. **First launch**: right-click `TUK.app` → **Open** (the build is ad-hoc signed; Gatekeeper will flag it once)
4. Grant Microphone, Notification, and Automation permissions when prompted

### Configure

Menu-bar `hand.tap` icon → **Preferences…**: sensitivity, cooldown, notification/sound toggles, launch-at-login, and the nudge message.

### License

[MIT](LICENSE)
