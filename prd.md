# TUK (툭)

## One-line Summary

AI 에이전트가 너무 조용할 때, 맥북을 툭 치면 진행 상황을 보고하는 물리적 독촉 앱.

---

# Problem

AI 코딩 에이전트(Claude Code, Codex CLI 등)를 사용할 때 사용자는 다음과 같은 불안함을 경험한다.

- 지금 작업 중인지 멈춘 건지 모르겠다.
- 무한 루프에 빠진 건 아닌지 모르겠다.
- 에러가 났는데 출력이 안 되는 건 아닌지 모르겠다.
- 진행 상황을 확인하려면 직접 메시지를 입력해야 한다.

현재 사용자의 행동은 다음과 같다.

1. 터미널을 바라본다.
2. 30초 기다린다.
3. 여전히 조용하다.
4. "지금 뭐 하고 있어?"
5. "진행 상황 알려줘"
6. "멈춘 거 아니지?"

결국 사용자는 반복적으로 에이전트를 독촉하게 된다.

---

# Vision

AI 에이전트를 위한 최초의 물리적 독촉 인터페이스.

사용자는 키보드를 입력하지 않는다.

그냥 맥북을 툭 친다.

---

# Core User Story

나는 Claude Code를 사용하는 개발자다.

에이전트가 너무 조용하면

맥북을 툭 치고

현재 진행 상황을 즉시 보고받고 싶다.

---

# User Flow

## Scenario 1

Claude Code 실행

↓

작업 지시

↓

5분간 출력 없음

↓

사용자가 맥북을 툭 침

↓

TUK 감지

↓

Claude Code에 자동 메시지 입력

↓

Claude 응답

"현재 API 마이그레이션 작업 중입니다.
총 12개 파일 중 8개 완료했습니다."

---

# MVP

## Trigger

맥북 충격 감지

- Accelerometer
- Sudden Motion Sensor
- 사용자 지정 민감도

예시

- 약하게 툭
- 보통
- 세게

---

## Action

현재 포커스된 터미널에 자동 입력

기본 메시지:

```text
What's your current status?

If you're blocked:
- explain the blocker

If you're working:
- summarize current progress in one sentence
```

사용자는 메시지를 수정 가능

---

## Feedback

툭 감지 시

- 짧은 진동 효과
- 효과음
- 상단 알림

예시

```text
👀 Agent nudged...
```

---

# Future Features

## Smart Nudge

작업 상태에 따라 다른 독촉

예시

5분 무응답

```text
Status update?
```

15분 무응답

```text
What are you currently working on?
```

30분 무응답

```text
Are you blocked?
```

---

## Auto Nudge

사용자가 치지 않아도

조용한 시간이 길어지면 자동 독촉

---

## Multi Agent

지원

- Claude Code
- Codex CLI
- Gemini CLI
- Cursor Agent
- Warp Agent

---

## Angry Mode

툭 횟수에 따라 독촉 강도 증가

1회

```text
Status?
```

3회

```text
Please explain current progress.
```

5회

```text
You have been silent for a while.
Summarize everything you've done.
```

---

# Why This Might Go Viral

사람들은 AI를 사람처럼 대하기 시작했다.

- 욕한다
- 칭찬한다
- 부탁한다
- 독촉한다

TUK은 그 행동을 물리적 인터페이스로 만든다.

사용자는

"AI를 독촉한다"

보다

"맥북을 툭 친다"

를 친구에게 보여주고 싶어한다.

---

# Positioning

Not a productivity tool.

A physical interface for AI agents.

---

# Tagline Options

조용하면 툭.

AI가 말이 없을 땐 툭.

Claude Code가 조용하면 맥북을 툭 치세요.

When your agent gets suspiciously quiet, TUK.

Give your AI a little TUK.