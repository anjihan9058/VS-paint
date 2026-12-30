# HALF DRAW · VS-paint

[에이전트 작업 지침](AGENTS.md) · [현재 상태와 다음 작업](docs/HANDOFF.md) · [시간별 변경 기록](CHANGELOG.md) · [검토와 머지](#검토와-머지)

같은 주제를 서로 보지 않고 나눠 그린 다음 한 장으로 공개하는 Roblox 협동 그림 게임입니다. 2인은 35초, 4인은 45초입니다. 그림은 128×128, 무료 기본 단위는 2×2입니다. 상점의 장식은 원본 픽셀을 바꾸지 않습니다.

![섬 위에서 본 광장](docs/images/island.jpg)

- **섬 광장**: 2인·4인 포털, 봇, 분수와 상점이 있고 풍차, 등대와 선착장까지 걸어갈 수 있습니다.
- **명예의 전당**: 결과 화면에서 받은 추천으로 주간·누적 순위를 매깁니다. 주간 1~3등은 시상대에 서고, 추천을 많이 받으면 살 수 없는 칭호와 의상을 얻습니다.
- **꾸미기**: 칭호, 의상, 화구, 발자국을 광장의 모두가 봅니다. 상점, 오늘의 꾸미기 무대, 다른 사람의 구경하기 카드에서 25초 동안 입어볼 수 있습니다.

위 그림과 아래 두 장은 게임 모듈을 그대로 실행해 그린 미리보기이며 Roblox 화면이 아닙니다.

| 입장 화면 | 상점 |
|---|---|
| ![광장 입장 화면](docs/images/arrival.jpg) | ![상점에서 입체파 화가 의상을 고른 화면](docs/images/shop.jpg) |

## 시작하기

[브라우저 체험판](docs/Preview.html)을 내려받아 열면 혼자 그려 볼 수 있습니다. 고양이 그림에서 내 영역을 그리면 나머지는 예시 그림으로 채워집니다. 체험판의 광장은 예전 모습입니다.

[체험판의 광장](docs/images/plaza.png) · [PC·모바일 체험판 캡처 보기](docs/QA.md#체험판-화면)

Roblox에서 함께 그리려면 아래 개발 절차로 장소 파일을 빌드합니다. Git에는 소스와 아이콘 생성기를 보관합니다.

1. `dist/HalfDraw.rbxlx`를 Roblox Studio로 엽니다. 광장, 카메라와 화면은 플레이 시작 시 생성됩니다.
2. 혼자 확인할 때는 오른쪽 위에서 원하는 인원 옆의 `봇 연습`을 누르거나 광장의 로봇에게 갑니다. 처음 온 프로필은 4초 뒤 2인 첫 판이 저절로 시작되고, 그다음부터는 포털로 걸어 들어가거나 버튼을 누릅니다. 10초 안에 모인 사람끼리 하고 빈자리만 봇이 채웁니다. 사람끼리의 매칭은 서버 및 클라이언트 테스트에서 2명 또는 4명으로 확인합니다.
   PC에서는 B 펜, E 지우개, G 채우기, C 색 집기, Z 취소, Y 다시, H 격자, [ ] 또는 휠로 굵기를 조절합니다. 우클릭은 전체 보기에서 색 집기, 확대 중에는 드래그로 종이 이동입니다.
3. 각 화면에서 같은 인원 버튼을 누릅니다. 결과 화면에서 작품 저장, 차단, 신고와 재매칭을 확인하세요.
4. Studio 첫 가상 사용자(-1)로 설정 → 관리자 모드를 엽니다. 칭호 또는 스킨을 선택해 대상 가상 UserId에 지급·회수하세요. 저장소는 기본적으로 현재 Studio 서버에서만 유지됩니다.

실판매는 꺼져 있습니다. Studio 밖의 매칭은 서버 설정에 지정한 경험에서만 열립니다. [현재 상태](docs/STATUS.md)에서 검증 범위와 남은 작업을 확인하세요.

## 라운드 도전과 명예의 전당

- **도화지**에서 `확대`를 누르면 가로와 세로가 두 배가 됩니다. `이동` 도구로 종이를 밀거나 오른쪽 위 작은 지도를 눌러 이동하세요. `전체`로 돌아와도 획과 실행 취소 기록은 유지됩니다. 접속 중에는 인원별로 마지막 확대 설정을 기억합니다.
- **도전**은 한 라운드에 하나씩 나옵니다. 무지개는 흰색 외 네 가지 색을 쓰고, 구석구석은 내 종이의 네 구역에 모두 그립니다. 각 색 또는 구역에 4픽셀 이상이 필요합니다. 이어 그리기는 분홍 눈금 두 곳까지 선을 잇습니다. 서버가 마지막 그림으로 판정합니다.
- **보상**은 사람끼리 플레이하고 완성 조건을 충족할 때 기본 10코인, 도전 성공 시 추가 5코인입니다. 5회·25회 성공하면 각각 도전 화가·빛의 화가 칭호가 열립니다. 전당의 진행 표시를 눌러 상점에서 확인할 수 있습니다.
- **전당**에서 이번 주와 누적 TOP 10을 확인할 수 있습니다. 한 판에서 다른 작가 한 명의 완성 조각을 추천합니다. 같은 사람이 준 표는 한국 시간 하루 최대 3개까지 집계됩니다. 주간은 월요일 0시에 바뀌며 새 표가 없을 때는 직전 주 시상대를 유지합니다. 봇 연습은 코인·칭호·추천 집계에서 제외합니다.

## 개발

저장소 루트에서 [Rokit](https://github.com/rojo-rbx/rokit) 또는 Aftman으로 `aftman.toml`에 고정된 도구를 설치합니다. 아이콘 생성에는 Node.js가 필요합니다.

~~~sh
rokit install
stylua --check --verify src tests
selene src tests
lune run tests/run.luau
node tools/PassIcons.mjs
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
| tools/PassIcons.mjs | 도구·그림판 상품 아이콘 7개. node tools/PassIcons.mjs로 PNG 재생성 |

## 판매·관리

src/server/ServerConfig.luau의 UniverseId, AdminUserIds, PassIds를 설정합니다. 같은 경험의 패스만 연결합니다. 운영자 ID는 Roblox 개인 UserId입니다. 그룹 ID와 Place ID는 각각 다릅니다. LiveCommerce는 기본 false입니다. 실험 가격은 문서 값이며 실제 표시가는 Roblox 조회값입니다.

[상품별 연결 가이드](docs/ADR/005-commerce.md)에서 13개 키와 아이콘, 지급 회수, 판매 중지 방법을 확인할 수 있습니다. 운영자 계정만 진열, 코인 가격, 수동 칭호·스킨 지급 및 신고 검토를 할 수 있습니다. 결제 성공 알림만으로 아이템을 지급하지 않습니다.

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
