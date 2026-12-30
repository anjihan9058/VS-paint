# HALF DRAW 인수인계

[작업 지침](../AGENTS.md) · [변경 기록](../CHANGELOG.md) · [검증 명령](../README.md#개발) · [열린 PR](https://github.com/anjihan9058/VS-paint/pulls)

## 현재 상태

2026-12-31 02:31 KST 기준으로 마지막 게임 코드 변경은 [d0bfbd7](https://github.com/anjihan9058/VS-paint/commit/d0bfbd724c432afcfade10f39b1e9b713ff51ce7)이다. [PR #3](https://github.com/anjihan9058/VS-paint/pull/3)은 작업 절차와 기록만 변경한다. 새 작업은 항상 GitHub의 최신 `origin/main`에서 시작한다. 위 커밋으로 되돌리지 않는다.

게임 코드는 당시 연결된 Studio 편집본과 대조했다. Roblox 라이브에 게시하지 않았다. Studio의 기본 저장소는 세션 메모리다. 새 환경에서는 [개발 절차](../README.md#개발)로 빌드한 `dist/HalfDraw.rbxlx`를 연다. `dist/`는 Git 추적 대상에서 제외한다.

## 기능별 시작점

| 작업 | 먼저 볼 파일 | 회귀 확인 |
| --- | --- | --- |
| 종료 후 이동 | [PlayService](../src/server/PlayService.luau), [RoundLock](../src/server/RoundLock.luau), [InputLock](../src/client/InputLock.luau) | 자동 종료, 직접 복귀, 재시작 중 리스폰 뒤 키보드와 조이스틱 이동 |
| 모바일 화면과 도화지 | [LobbyLayout](../src/shared/LobbyLayout.luau), [DrawingLayout](../src/shared/DrawingLayout.luau), [DrawingController](../src/client/DrawingController.luau) | 상단 안전 영역, 2배 확대, 지도와 이동 도구, 실행 취소, 결과 버튼 |
| 시작 방식과 봇 채우기 | [PlayService](../src/server/PlayService.luau), [QueueService](../src/server/QueueService.luau), [PlazaTown](../src/server/PlazaTown.luau), [GuideController](../src/client/GuideController.luau) | 첫 판 4초, 이후 10초, 포털 걸어 들어가기, 사람 둘 이상과 봇이 섞인 판의 보상과 추천 |
| 라운드 도전 | [Challenge](../src/shared/Challenge.luau), [MatchService](../src/server/MatchService.luau), [ProfileRules](../src/server/ProfileRules.luau) | 연속 도전 배정, 중복 보상 방지, 봇전 제외, 5회·25회 칭호 |
| 명예의 전당 | [HonorRules](../src/server/HonorRules.luau), [HonorService](../src/server/HonorService.luau), [HallController](../src/client/HallController.luau) | 추천 일일 한도, 주간 전환, TOP 10 권한, Studio 예시와 실제 기록 구분 |

## 다음 검증 순서

1. **Studio 다중 클라이언트**에서 2명과 4명으로 같은 모드를 선택한다. 각자 그림을 완성하고 결과에서 추천한다. 한 명이 중간에 나가거나 재시작해도 다른 참가자의 복귀와 이동이 정상인지 확인한다.
2. **실제 모바일 기기**에서 가로 화면의 메뉴·점프·조이스틱 간섭, 화면 가장자리 그리기와 확대 이동을 확인한다. 기존 검증은 iPhone 7, iPhone 17 Pro, iPad Air 5세대 시뮬레이션이었다.
3. **별도 테스트 환경**이 확보되면 서버 두 곳의 주간·누적 순위 반영과 재접속 후 저장 상태를 대조한다. 현재 검증은 Studio 메모리에서 가상 투표자 한 명의 다섯 표 중 세 표만 집계한 결과다. 운영 데이터로 시험하지 않는다.

## 인수인계를 갱신할 때

현재 상태, 마지막으로 확인한 코드, 검증 환경, 미해결 문제와 재현 순서를 갱신한다. 이력은 [CHANGELOG.md](../CHANGELOG.md)에 추가한다. 검증하지 않은 항목은 완료로 표시하지 않는다. PR과 라이브 게시를 구분하고, 로컬 전용 파일에 의존하지 않도록 재현 명령을 남긴다.
