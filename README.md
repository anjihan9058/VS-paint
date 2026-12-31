# HALF DRAW · VS-paint

[한국어·영어 플레이, 퀴즈 채점 및 번역 추가 방법](docs/LOCALIZATION.md)

[이번에 한 일(사진)](docs/UPDATES.md) · [에이전트 작업 지침](AGENTS.md) · [현재 상태와 다음 작업](docs/HANDOFF.md) · [시간별 변경 기록](CHANGELOG.md) · [검토와 머지](#검토와-머지)

같은 주제를 서로 보지 않고 나눠 그린 다음 한 장으로 공개하는 Roblox 협동 그림 게임입니다. 쉬운 주제는 25초, 어려운 주제는 60초이고 그리기 전에 화면에 알려 줍니다. 모든 참가자는 128×128 정사각형을 한 장씩 받습니다. 완성하면 2인은 256×128, 4인은 256×256으로 이어집니다. 1픽셀 펜부터 레이어까지 모든 그리기 도구가 무료입니다. 상점의 장식은 원본 픽셀을 바꾸지 않습니다.

[상세 페이지용 40초 가로 영상](docs/discovery/half-draw-global-40s.mp4) · [‘숟가락과 포크의 춤’ 16초 영상](docs/discovery/half-draw-dance-ko.mp4) · [소개 이미지와 한영 문구](docs/discovery/README.md) · [신규 꾸미기 17종의 획득 조건](docs/SHOWPIECES.md)

주제는 총 661개로 기본 53개와 웃긴 주제 608개입니다. [25초 추가 주제 60개](src/shared/QuickTopics.luau)에는 ‘쪽쪽이 문 상어’와 ‘오이의 오이 팩’이 있습니다. 25초에는 ‘졸린 별’ 같은 짧은 주제가 나옵니다. 60초 상황극 451개에는 [기존 40개](docs/images/story-sketches.png)와 [새 장면 411개](src/shared/ScenePairs.luau)가 있습니다. 같은 서버에서 상황극이 두 판 연속 빠지면 다음 판에 반드시 등장합니다.

![섬 위에서 본 광장](docs/images/island.jpg)

- **섬 광장**: 2인·4인 포털, 봇, 분수와 상점이 있고 풍차, 등대와 선착장까지 걸어갈 수 있습니다.
- **명예의 전당**: 결과 화면에서 받은 추천으로 주간·누적 순위를 매깁니다. 주간 1~3등은 시상대에 서고, 추천을 많이 받으면 살 수 없는 칭호와 의상을 얻습니다. 안쪽 1층과 2층에는 추천을 많이 받은 그림이 걸리고, 바깥의 둥근 전시장에는 내 작품이 걸립니다.
- **꾸미기**에서 의상과 날개, 오라를 함께 착용할 수 있습니다. 빙글빙글 색연필은 처음부터 무료입니다. 전당 보상을 누르면 잠긴 보상도 상점에서 미리 볼 수 있습니다. 입어보기가 허용된 상품은 광장에서 25초 동안 입어 볼 수 있습니다.

위 그림과 아래 두 장은 게임 모듈을 그대로 실행해 그린 미리보기이며 Roblox 화면이 아닙니다.

| 입장 화면 | 상점 |
|---|---|
| ![광장 입장 화면](docs/images/arrival.jpg) | ![상점에서 입체파 화가 의상을 고른 화면](docs/images/shop.jpg) |

## 시작하기

[브라우저 체험판](docs/Preview.html)을 내려받아 열면 혼자 그려 볼 수 있습니다. 고양이 그림에서 내 영역을 그리면 나머지는 예시 그림으로 채워집니다. 체험판은 이전 광장과 그림판을 사용합니다. 최신 그림판은 아래 Studio 화면과 빌드에서 확인하세요.

[체험판의 광장](docs/images/plaza.png) · [PC·모바일 체험판 캡처 보기](docs/QA.md#체험판-화면)

Roblox에서 함께 그리려면 아래 개발 절차로 장소 파일을 빌드합니다. Git에는 소스와 아이콘 생성기를 보관합니다.

1. `dist/HalfDraw.rbxlx`를 Roblox Studio로 엽니다. 광장, 카메라와 화면은 플레이 시작 시 생성됩니다.
2. 혼자서도 확인할 수 있습니다. 처음 온 프로필은 광장에 서고 3초 뒤 2인 첫 판이 저절로 시작되고, 그다음부터는 포털로 걸어 들어가거나 버튼을 누릅니다. 10초 안에 모인 사람끼리 하고 빈자리만 봇이 채웁니다. 사람끼리의 매칭은 서버 및 클라이언트 테스트에서 2명 또는 4명으로 확인합니다.
3. 각 화면에서 같은 인원 버튼을 누릅니다. 결과 화면에서 작품 저장, 차단, 신고와 재매칭을 확인하세요.
4. Studio 첫 가상 사용자(-1)로 설정 → 관리자 모드를 엽니다. **입어보기**에서 꾸미기를 누르면 바로 입고, 저장되지 않습니다. 계정에 지급·회수하려면 상품 관리에서 받을 사람을 고르세요. 저장소는 기본적으로 현재 Studio 서버에서만 유지됩니다.

실판매는 꺼져 있습니다. Studio 밖의 매칭은 서버 설정에 지정한 경험에서만 열립니다. [현재 상태](docs/STATUS.md)에서 검증 범위와 남은 작업을 확인하세요.

## 그림 퀴즈

광장 위의 **퀴즈 → 혼자 퀴즈**에서 다른 사람이 그린 그림의 주제를 맞혀 보세요. 글자 수와 초성을 보고 제목 전체를 직접 입력합니다. 띄어쓰기는 자유롭고 핵심 단어만 적으면 오답입니다. 퀴즈 제한 시간은 짧은 제목 15초, 긴 제목 25초, 새 상황극 60초입니다. 5문제를 끝내면 정답당 3코인에 만점 보너스 5코인을 더해 하루 최대 60코인을 받습니다. 한국 시간 자정에 한도가 초기화됩니다.

참여자 모두 동의하고 심사를 통과한 그림 중 사람끼리 그린 작품을 먼저 보여 줍니다. 다음은 사람과 봇의 합작이고, 부족한 문제만 봇 그림으로 채웁니다. 결과에서 **저장하고 출품**을 선택하세요. 채택되면 그린 사람 모두에게 작품당 한 번씩 5코인을 지급합니다. 개인 저장만 해도 되고 **내 작품 → 상세 보기**에서 출품하거나 취소할 수 있습니다. [퀴즈 규칙과 출품 방법](docs/QUIZ.md)

광장 왼쪽의 **퀴즈 광장**에서는 다 같이 맞힙니다. 책상에 앉아 큰 종이에 걸린 그림의 제목을 쓰면 정답과 얼마나 비슷한지 %로 알려 줍니다. 가장 먼저 맞힌 1등이 5코인을 받고, 그림을 그린 사람은 추천을 받을 때마다 3코인을 받습니다. 사람이 적으면 봇이 빈자리를 채웁니다.

## 그림판

![가로 화면에서 팔레트와 도구 사이에 펼친 개인 도화지](docs/images/canvas-palette.jpg)

| 색상환과 밝기 막대 | 바탕과 표정을 나눈 레이어 |
|---|---|
| ![색상환과 밝기 조절](docs/images/canvas-wheel.jpg) | ![투명 레이어 미리보기](docs/images/canvas-layers.jpg) |

세 장 모두 Studio의 iPhone 17 Pro 가로 화면에서 캡처했습니다. 4인 봇 연습에서 도형과 레이어를 보여 주려고 별을 그렸습니다.

1. **색을 고릅니다.** 기본·파스텔·진한색에 각각 36가지가 있습니다. 최근 색을 다시 누르거나 현재 색을 눌러 색상환과 밝기를 조절하세요. 지우개·스포이트·이동을 쓰다가 색을 고르면 바로 펜으로 돌아갑니다.
2. **도구를 고릅니다.** 굵기는 1~24픽셀로 도구마다 기억합니다. 불투명도를 낮춰 같은 획을 겹쳐도 한 번만 칠해집니다. 마커를 다시 누르면 마름모를 고를 수 있습니다. 직선과 도형은 끌면서 크기를 확인하고 손을 떼면 확정됩니다.
3. **레이어를 나눕니다.** 최대 3장까지 추가·복제하고 순서를 바꾸거나 숨길 수 있습니다. 채우기와 지우개는 선택한 층에만 적용됩니다. 휴지통은 확인 후 그 층을 비웁니다. 획·도형·레이어 편집은 최대 30회 되돌릴 수 있습니다.
4. **세밀한 부분은 `2×`로 확대합니다.** 이동 도구로 종이를 밀거나 작은 지도를 눌러 이동하세요. `1×`로 돌아와도 편집 기록은 유지됩니다. 접속 중에는 인원별 마지막 배율을 기억합니다.
5. **완성작을 눌러 크게 봅니다.** 결과 화면과 내 작품에서 모두 가능합니다. 저장하면 보이는 레이어를 합친 한 장이 남습니다. 편집 내역은 저장되지 않습니다.

광장의 **메뉴 → 내 작품**을 열면 선택한 한 장을 목록 옆에 크게 보여 줍니다. 그림을 누르면 전체 화면으로 펼쳐집니다. 상세 보기를 눌러 참여자를 확인하고 목록으로 돌아와도 선택을 기억합니다.

![휴대폰 가로 화면에서 내 작품을 연 모습](docs/images/gallery-mobile.jpg)

| PC 단축키 | 동작 |
|---|---|
| B / 1, M / 2, E / 3 | 펜, 마커, 지우개 |
| G / 4, C / 5, L / 6, 7 | 채우기, 스포이트, 직선, 도형 선택(사각형·타원·별) |
| V / 8, H / 9, X | 이동, 격자 켜기·끄기, 배율 변경 |
| Z, Y 또는 Shift+Z | 실행 취소, 다시 실행 |
| `[` `]` 또는 마우스 휠 | 굵기 조절 |
| 마우스 오른쪽 버튼 | 전체 보기에서 색 집기, 확대 중 드래그로 이동 |

## 라운드 도전과 명예의 전당

- **도전**은 한 라운드에 하나씩 나옵니다. 무지개는 흰색 외 네 가지 색을 쓰고, 구석구석은 내 종이의 네 구역에 모두 그립니다. 각 색 또는 구역에 4픽셀 이상이 필요합니다. 이어 그리기는 분홍 눈금 두 곳까지 선을 잇습니다. 서버가 마지막 그림으로 판정합니다.
- **보상**은 사람끼리 플레이하고 완성 조건을 충족할 때 기본 10코인, 도전 성공 시 추가 5코인입니다. 5회·25회 성공하면 각각 도전 화가·빛의 화가 칭호가 열립니다. 전당의 진행 표시를 눌러 상점에서 확인할 수 있습니다.
- **전당**에서 이번 주와 누적 TOP 10을 확인할 수 있습니다. 한 판에서 다른 작가 한 명의 완성 조각을 추천합니다. 같은 사람이 준 표는 한국 시간 하루 최대 3개까지 집계됩니다. 주간은 월요일 0시에 바뀌며 새 표가 없을 때는 직전 주 시상대를 유지합니다. 사람 한 명과 봇만 있는 판은 코인·칭호·추천 집계에서 제외합니다.

## 개발

저장소 루트에서 [Rokit](https://github.com/rojo-rbx/rokit) 또는 Aftman으로 `aftman.toml`에 고정된 도구를 설치합니다. 아이콘 생성에는 Node.js가 필요합니다. 칭호 그림을 만들거나 대조할 때는 Zstd를 지원하는 Node.js 22.15 이상을 사용합니다.

~~~sh
rokit install
stylua --check --verify src tests tools/PromoDance.luau tools/RenderCrests.luau tools/ReelBoards.luau tools/RenderReel.luau tools/RenderStories.luau
selene src tests tools/PromoDance.luau tools/RenderCrests.luau tools/ReelBoards.luau tools/RenderReel.luau tools/RenderStories.luau
lune run tests/run.luau
lune run tools/RenderReel.luau
lune run tools/RenderStories.luau
node tools/PassIcons.mjs
node tools/BakeCrests.mjs --check
rojo build default.project.json -o dist/HalfDraw.rbxlx
rojo serve default.project.json
~~~

`rojo serve`는 실시간 동기화할 때만 실행합니다. 테스트용 빈 장소에서 [Rojo 플러그인](https://rojo.space/docs/v7/getting-started/installation/)으로 로컬 포트 34872에 연결합니다. [Rojo 프로젝트 구조](https://rojo.space/docs/v7/project-format/)와 [새 게임 작업 절차](https://rojo.space/docs/v7/getting-started/new-game/)를 참고하세요.

| 원본 | Studio 내부 |
|---|---|
| src/shared | ReplicatedStorage/HalfDraw |
| src/server | ServerScriptService/HalfDraw |
| src/client | StarterPlayer/StarterPlayerScripts/HalfDraw |
| tests | Lune 전용 테스트. 플레이어에게 복제하지 않음 |
| tools/RenderCrests.luau, tools/BakeCrests.mjs | [칭호 그림 생성 및 검증](docs/SHOWPIECES.md) |
| tools/RenderReel.luau, tools/ReelBoards.luau | 상세 페이지용 그림 재생과 합성 검증. [사용법](docs/discovery/README.md#재촬영과-원본-확인) |
| tools/PromoDance.luau | [Studio 광고 촬영용](docs/discovery/README.md). 장소 파일에 포함하지 않음 |
| tools/PassIcons.mjs | 도구·그림판 상품 아이콘 7개. node tools/PassIcons.mjs로 PNG 재생성 |

## 판매·관리

src/server/ServerConfig.luau의 UniverseId, AdminUserIds, CoinPacks를 설정합니다. 꾸미기는 코인으로 사고 Robux로는 코인만 삽니다. 같은 경험의 개발자 상품만 연결합니다. 운영자 ID는 Roblox 개인 UserId입니다. 그룹 ID와 Place ID는 각각 다릅니다. LiveCommerce는 기본 false입니다. 실험 가격은 문서 값이며 실제 표시가는 Roblox 조회값입니다.

[코인 상품과 가격 안내](docs/ADR/005-commerce.md)에서 만들 상품, 가격표, 지급·회수, 판매 중지 방법을 확인할 수 있습니다. 예전 도구 패스는 상점과 관리 목록에서 제외했습니다. 운영자 계정만 진열, 코인 가격, 수동 칭호·스킨 지급 및 신고 검토를 할 수 있습니다. 결제 성공 알림만으로 아이템을 지급하지 않습니다.

## 공개 전

자유 그림과 시간제 공개도 [Roblox의 자유 창작 설문](https://create.roblox.com/docs/production/promotion/content-ratings)에 해당합니다. 공식 문서에서 만 16세 이상 접근 제한을 확인했습니다. 실제 등급과 운영 준비를 검증한 뒤 해당 경험에서만 FreeFormReviewed를 켭니다. 이 설정만으로 정책 준수가 보장되지 않습니다. 공개 갤러리는 비활성입니다.

- [기준 명세](docs/MASTER_SPEC.md) · [진행표](docs/STATUS.md) · [커밋별 검토 순서](docs/PR_MAP.md)
- [그래픽과 이미지 API](docs/ADR/001-visuals.md) · [통신과 좌표](docs/ADR/002-protocol.md)
- [안전 운영](docs/ADR/003-safety.md) · [개인 작품 저장](docs/ADR/004-storage.md)
- [QA 기록](docs/QA.md) · [비공개 운영 및 롤백](docs/RELEASE.md)

## 검토와 머지

모든 변경은 최신 `origin/main`에서 작업 브랜치를 만들고 PR로 제출합니다. 문서 수정도 동일합니다. `main`에 직접 push하지 않습니다. 변경 내용과 한국 시간, 검증 결과, 남은 작업, PR 링크를 [변경 기록](CHANGELOG.md)에 추가하고 [인수인계](docs/HANDOFF.md)를 최신 상태로 유지합니다.

저장소 소유자가 요청한 작업은 PR 검증 후 머지까지 승인한 것으로 봅니다. 별도의 보류 요청이 있으면 중단합니다. GitHub에 필수 검사나 승인 규칙이 있으면 모두 충족해야 하며 우회하지 않습니다. 필수 검사가 없으면 [개발](#개발)의 로컬 포맷·린트·테스트·빌드·아이콘 생성 결과를 PR에 기록하고, 최종 변경과 충돌 여부를 확인한 뒤 **squash merge**합니다. 로컬 통과와 GitHub CI 통과를 구분합니다.

### 검토와 CI

[CI 템플릿](.github/ci.yml)은 현재 비활성 상태입니다. GitHub Actions 워크플로를 등록할 권한이 있는 계정으로 파일을 `.github/workflows/ci.yml`로 이동하면 PR과 main 푸시에서 검사와 빌드가 실행됩니다. 성공한 실행의 HalfDraw 아티팩트에 장소 파일과 `tools/PassIcons.mjs`로 만든 아이콘 7개가 포함됩니다. 나머지 6개는 `docs/images/passes`에 있습니다.

브랜치 보호와 필수 검사 지정은 저장소에서 별도로 설정합니다. 스크립트는 Git을 원본으로 유지합니다. 비밀번호·쿠키·인증키를 프로젝트에 저장하지 않습니다.
