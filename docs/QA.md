# 검증 기록과 테스트 계획

## 자동 검사

| 검사 | 검증 범위 |
|---|---|
| StyLua 2.1.0 · Selene 0.28.0 | 소스와 테스트의 포맷, 구문 트리, 린트 오류 및 경고 |
| Lune 0.9.4 | Luau 파일 70개 컴파일, 테스트 15개 묶음 통과 |
| 합성 | 2인 배정 2가지와 4인 배정 24가지에서 매번 128×128의 모든 픽셀 대조. 이탈 영역 배경색 검사 |
| 매칭 | 24명으로 2인 매치 6개, 4인 매치 3개를 모의 실행. 개인 배정, 공개 전 그림 데이터 제외, 모드별 마감 시점 확인 |
| 그리기 | 빠른 드래그, 채우기, 실행 취소, 1px 권한, 순번과 ACK 재전송, 기한 종료 후 입력 거절 |
| 프로필·상점·운영 | 저장·삭제 규칙, 패스 보유 여부에 따른 권한, 코인 차감, 지급·회수, 관리자 판정과 신고 규칙 |
| Rojo 7.5.1 | 장소 파일 생성. 서버 Script 1개, LocalScript 1개, ModuleScript 43개 확인 |
| Roblox Studio 0.751 | 게시하지 않은 장소를 열고 실제 모듈로 2인·4인 채우기, 합성, 압축·복원을 검사 |
| Studio 로컬 서버와 클라이언트 1개 | 광장, 프로필, 2인 대기와 취소, 관리자 칭호 지급·회수 확인. 테스트용 상태와 합성 데이터를 보내 2인·4인 그림판과 결과 UI가 표시되고 광장으로 복귀하는지 확인 |
| Chrome 체험판 | 1280×820 마우스, 390×844·320×640·844×390 터치 에뮬레이션에서 그리기, 채우기, 취소·복원, 완료 취소, 리액션, 재시작 |

Lune의 동시 매치는 서버 로직을 메모리에서 실행합니다. Chrome에서는 [체험판](Preview.html)의 로컬 예시 그림을 사용합니다. Roblox 기기의 실제 응답 시간과 메모리, 게시된 경험의 DataStore 및 Game Pass는 아래 수동 점검표에 기록합니다.

## 재현 방법

1. [저장소의 개발 절차](../README.md#개발)대로 고정 버전 도구를 설치합니다.
2. `stylua --check --verify src tests`와 `selene src tests`를 실행합니다. `halfdraw.yml`은 Roblox 표준 라이브러리를 확장해 Lune의 문자열 모듈 경로와 Luau의 선택적 assert 메시지를 허용합니다.
3. `lune run tests/run.luau`로 전체 파일의 구문과 테스트를 확인합니다. `node tools/PassIcons.mjs`와 `rojo build default.project.json -o dist/HalfDraw.rbxlx`로 아이콘과 장소를 생성합니다.
4. Studio에서 새로 빌드한 장소를 열어 아래 항목을 확인합니다.

## Studio 로컬 검사

빌드한 장소를 [Studio CLI](https://create.roblox.com/docs/studio/cli)에서 열면 [StudioSmoke.luau](../tests/StudioSmoke.luau)가 두 부트스트랩의 위치, 비공개 기본 설정, 모든 픽셀의 배정과 압축 복원을 검사합니다. 이 파일은 Lune에서 컴파일만 하며 Roblox 플레이어에게 전송되지 않습니다.

~~~powershell
$studio = Get-ChildItem "$env:LOCALAPPDATA\Roblox\Versions" -Filter RobloxStudioBeta.exe -Recurse |
    Sort-Object LastWriteTime -Descending | Select-Object -First 1
$place = (Resolve-Path ./dist/HalfDraw.rbxlx).Path
$check = (Resolve-Path ./tests/StudioSmoke.luau).Path
$log = Join-Path $PWD "dist/studio-smoke.log"
$arguments = '--task RunScript --localPlaceFile "{0}" --runScriptFile "{1}" --outputFile "{2}" --quitAfterExecution' -f $place, $check, $log
Start-Process -FilePath $studio.FullName -ArgumentList $arguments -WindowStyle Hidden -Wait
Select-String -LiteralPath $log -Pattern '^HALFDRAW_STUDIO_'
~~~

정상 종료하면 두 모드의 `HALFDRAW_STUDIO_COMPOSE`와 마지막 `HALFDRAW_STUDIO_OK`가 출력됩니다.

다중 클라이언트는 두 가지 방법으로 시도했습니다. 동시에 시작했을 때 두 번째 Studio 클라이언트가 응답하지 않았고, 한 명씩 추가했을 때도 한 명만 대기열에 들어온 상태에서 제한 시간을 넘겼습니다. 2인·4인 전체 라운드는 다중 클라이언트 환경에서 다시 검증해야 합니다.

## 체험판 화면

아래 이미지는 [브라우저 체험판](Preview.html)의 실제 캡처입니다. 모바일 입력은 Chrome의 터치 에뮬레이션으로 확인했습니다.

| PC 그림판 | 모바일 그림판 |
|---|---|
| ![고양이의 왼쪽 반을 마우스로 그린 화면](images/drawing.png) | <img src="images/mobile.png" alt="왼쪽 위 조각을 터치로 그린 화면" width="235"> |

![직접 그린 왼쪽과 예시 오른쪽을 합친 결과](images/result.png)

## Studio 수동 점검표

- [ ] Studio에서 새 비공개 테스트 경험 또는 로컬 빌드 장소를 연다. 편집 화면은 비어 있을 수 있다. 게임을 실행하면 서버가 광장을 만든다. 기존 Baseplate나 SpawnLocation이 있는 프로젝트는 새 장소에서 먼저 검증한다.
- [ ] 광장에서 포털 2곳, 봇 2곳, 내 작품과 상점의 상호작용을 확인한다. 기존 장소에 동기화했다면 Lighting의 Technology와 TextChatService의 ChatVersion이 default.project.json과 같은지 확인한다. 배경음악과 효과음을 각각 끄고 켠다.
- [ ] 서버 및 클라이언트 테스트를 2명, 4명으로 각각 시작한다. 첫 플레이어에서 설정 → 관리자 모드가 보이고 다른 가상 계정은 보이지 않는지 확인한다.
- [ ] 포털과 HUD를 각각 사용한다. 같은 플레이어 중복 대기, 취소, 다른 모드 제안, 준비 중 종료, 그리기 중 종료를 재현한다. 차단한 사용자끼리 매칭되지 않는지 확인한다.
- [ ] 각 가장자리에 겹치지 않는 고유 색상을 그리고 한 줄로 접합한다. 다른 기기에서 그리는 중 원본이 수신되지 않는지 확인한다. 마지막 10초, 3초 준비, 35/45초 그리기, 결과 15초, 재참가를 측정한다.
- [ ] 1/2/4/8px, 마름모 펜, 배경 지우기, 채우기, 31회 이상 Undo와 Redo, 빠른 드래그, 손가락 추가, 기기 회전, 완료 취소와 포커스 이탈을 검사한다.
- [ ] 이미지 API를 켜거나 끈 별도 비공개 경험에서 기본 및 대체 렌더러를 확인한다. 초고밀도 패턴의 표시 축소 경고와 원본 보존을 확인한다.
- [ ] 가상 네트워크 지연을 늘려 승인 유실 시 재전송, 늦은 결과, 타임아웃 직전 입력과 프레임 급락을 기록한다. 기한 뒤 입력은 결과에 들어가지 않아야 한다.
- [ ] 무료와 보유 계정, 패스 취소와 재접속, 가격·진열 변경 중 구매, 중복 코인 요청, 지급 내역과 실제 구매가 겹친 상태의 회수를 확인한다.
- [ ] 별도 테스트 DataStore에서 정상, 읽기 실패, 쓰기 실패, 제한 초과, 종료 직전 쓰기, 작품 20개 한도, 삭제·재접속, 신고 보류, 기각·숨김과 재열람을 확인한다.
- [ ] 실기기 24인 동시 매치에서 MicroProfiler와 Developer Console을 사용한다. 10회 이상 반복 후 메모리 증가, CPU와 렌더 단계, 프레임 시간 분포, 초당 이벤트·전송량과 저장 요청 예산을 기록한다. 저사양 모바일 목표는 30FPS 이상이다.

## 결과 기록

| 빌드 | 기기·OS | 화면/입력 | 인원·지연 | 렌더러 | FPS와 프레임 시간 | 메모리 변화 | 요청 예산 | 증거 |
|---|---|---|---|---|---|---|---|---|
| 미측정 | PC | 마우스 | 2/4 | 기본 | — | — | — | PR 첨부 |
| 미측정 | 모바일 | 세로/가로 | 2/4 | 기본/대체 | — | — | — | PR 첨부 |
| 미측정 | 혼합 | 동시 | 24 | 혼합 | — | — | — | PR 첨부 |
