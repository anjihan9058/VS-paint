# HALF DRAW 인수인계

[작업 지침](../AGENTS.md) · [변경 기록](../CHANGELOG.md) · [검증 명령](../README.md#개발) · [열린 PR](https://github.com/anjihan9058/VS-paint/pulls)

## 2027-01-01 07:06:32 KST · 주제와 퀴즈 20개 언어판

- **PR** [#34](https://github.com/anjihan9058/VS-paint/pull/34) · 생성 2027-01-01 07:07:15 KST · 기준 9baa21c · [언어 운영](https://github.com/anjihan9058/VS-paint/blob/main/docs/LOCALIZATION.md)
- **변경** 아랍어 제외 11개 언어판을 추가했다. 20개 언어판에 각각 주제 661개와 UI 키 1,054개를 연결했다. Language, QuizText, QuizAnswer에서 중국어와 필리핀어 코드, 대소문자, 성조, 힌디어 숫자와 결합 문자 처리를 보완했다.
- **검증** StyLua, Selene 경고·오류 0건, Lune 36개 모음, Rojo 빌드, 릴·상황극 렌더, 아이콘 생성, 칭호 27개 대조, git diff --check 통과. 모의 광장과 개인 퀴즈에서 제목·정답·힌트·중복·서식을 검사했다.
- **남음** 원어민 감수 전인 번역 초안이다. 특히 말레이어 어휘와 긴 상황극의 주체·동작을 우선 대조한다. Studio와 실기기에서 두 계정으로 78·123·151번 그림, 광장 퀴즈와 세로·가로 버튼 폭 및 힌디어 조합 입력을 확인한다. Roblox 게시와 대시보드 변경은 하지 않았다.

## 9개 언어 플레이

2027-01-01 06:41:08 KST · 기준 d07b5d6 · [#33](https://github.com/anjihan9058/VS-paint/pull/33) · 생성 2027-01-01 06:41:53 KST

- 한국어·영어에 포르투갈어(브라질), 스페인어, 프랑스어, 독일어, 인도네시아어, 일본어, 태국어를 추가했다. 언어마다 661개 제목과 퀴즈를 연결하고 8개 번역표에 화면·간판·꾸미기·운영 안내 등 1,054개 키를 담았다. #29 코인 상점과 #32 퀴즈 쇼 문구도 반영했다.
- StyLua, Selene 경고·오류 0건, Lune 36개 모음(언어별 정답·힌트와 광장 모의 테스트 포함), Rojo 빌드, git diff --check 통과. 릴·상황극 렌더, 아이콘 7개와 칭호 27개 검사 완료.
- 기계번역 후 일부 직접 수정. 원어민 감수, Studio·실기기·실제 혼합 언어 서버 미검증. Creator Dashboard, 결제 설정 변경과 Roblox 게시 없음. [언어 운영](LOCALIZATION.md)의 모바일·간판·공동 퀴즈 절차부터 확인한다. 아래 한영 작업은 이전 기록이다.

## 꾸미기 가격과 코인 충전

2027-01-01 05:47:36 KST · `claude/project-thread-pvpqza` · [#29](https://github.com/anjihan9058/VS-paint/pull/29)

- 다음은 소유자가 [코인 상품 네 개](ADR/005-commerce.md#코인-상품-만들기)를 만들고 `ServerConfig`의 `CoinPacks`에 ID를 넣는 것이다. 그 전에는 충전 단추가 보이지 않는다.
- 새 꾸미기는 `Catalog`에 `cost`를 적으면 상점에 바로 연결된다. 기록 상품에 값을 매길 때는 `ProfileRules`의 `earlier`도 고친다.
- Studio에서 상점 네 탭과 충전 화면, 테스트 결제를 확인한다. Studio 결제는 실제 Robux가 나가지 않는다.

## 한국어·영어 플레이

2027-01-01 05:55:12 KST · 기준 ec6e18f · [#31](https://github.com/anjihan9058/VS-paint/pull/31) · 생성 2027-01-01 05:55:57 KST

- 주제 661개에 고정 영문 제목을 연결하고 주요 플레이 화면과 안내 문구를 번역했다. 첫 Hello가 세션 언어를 정하고 그림 퀴즈와 광장에서는 참가자별 언어로 힌트·길이·답을 처리한다. 한국어 외에는 영어를 사용한다.
- StyLua, Selene, Lune 35개 모음(영어 전 제목 및 한영 광장 모의 테스트 포함), Rojo, git diff --check 통과. 릴과 상황극 렌더, 아이콘 7개 생성, 칭호 18개 검사 완료.
- Studio 및 실기기, 실제 혼합 언어 서버, 원어민 감수 미확인. 일부 간판·아이템명·동적 알림·운영자 문구는 한국어다. Creator Dashboard 설정 변경과 Roblox 게시 없음.
- [언어 운영](LOCALIZATION.md)의 두 계정 확인 절차를 따른다. 새 주제는 TopicsEn에도 같은 ID로 추가한다. 새 언어는 입력 정규화와 힌트까지 함께 개발한다.

## 25초 주제 업데이트

2027-01-01 05:09:03 KST · [#25](https://github.com/anjihan9058/VS-paint/pull/25) · 생성 2027-01-01 05:09:41 KST

- 602~661번에 25초 주제 60개를 추가하고 78번 오이 싫어하는 고양이도 25초로 옮겼다. 총 661개 중 웃긴 25초 주제는 98개다. 봇은 원래 스케치 위에 소품을 그린다.
- [QuickTopics](../src/shared/QuickTopics.luau) 끝에만 추가한다. 151~601번만 긴 상황극이다. 기존 ScenePairs 배열은 601번에서 끝나도록 유지하고 분류에는 TopicRules.isStory를 사용한다.
- StyLua, Selene, Lune 33개 모음, Rojo 빌드, 릴·상황극 렌더, 아이콘 생성, 칭호 검사, git diff --check 통과. Studio에서 2인·4인 공개 시 소품 위치와 모바일 제목, 광장 퀴즈 시간을 확인한다. 실기기 미검증, Roblox 미게시.

## 현재 상태

2027-01-01 05:57:03 KST · `claude/project-thread-3e5h3w` · 기준 `9bc6a24` · [#32](https://github.com/anjihan9058/VS-paint/pull/32)

- 퀴즈 광장의 답 공개, 무대, 순위표는 `QuizShow`가 만든다. 단계는 서버가 보낸 결과 마감 시각으로 계산하고 길이는 `Config.QuizPlaza`의 `Reveal`, `Stage`, `Result`, `Missed`에 있다. Studio에서 확인할 것: 정답자 아바타가 앉은 자세로 복제되지 않고 서서 환호하는지(R6와 R15), 봇이 책상을 옮길 때 머리와 팔이 따라가는지, 문제에서 결과로 넘어갈 때 카메라가 한 번만 바뀌는지, 휴대폰에서 느려지지 않는지.
- 사람 2명 이상으로 답판의 %, 표정과 누적 점수가 서로에게 보이는지 본다.

## 이전 점검

2027-01-01 05:10:20 KST · `claude/project-thread-qqroli` · 기준 `0180677` · [#26](https://github.com/anjihan9058/VS-paint/pull/26)

- 로비 위쪽 버튼은 `LobbyController`의 `topMenu`에 있다. 펼친 칸의 이름은 `app.drawer`에 남고, 다른 화면을 열거나 대기를 시작하면 비운다. Studio에서 퀴즈와 메뉴를 열고 광장을 눌러 닫히는지, 책상에 앉으면 사라지는지 본다.

2027-01-01 05:01:49 KST · `claude/project-thread-3e5h3w` · 기준 `0180677` · [#22](https://github.com/anjihan9058/VS-paint/pull/22)

- 아이폰은 자판이 뜰 때 화면 전체를 밀어 올린다. 밀린 양은 `QuizBoardController`의 `pushed`가 계산하고 `LobbyLayout.typing`이 보이는 부분에 배치한다. 다음은 아이폰 가로·세로와 안드로이드에서 답 칸을 눌러 보는 것이다. 메뉴의 **그림 퀴즈** 답 칸은 고치지 않았으니 같은 문제가 있는지 함께 본다.
- 퀴즈 광장 봇의 모양은 `PlazaQuiz`의 `styles`와 `avatar`에 있다. Studio에서 머리와 머리카락이 겹쳐 보이지 않는지, 문제가 나오면 이름표가 이름과 %로 바뀌었다가 끝나면 돌아오는지 본다.

## 이전 작업

2027-01-01 05:03:26 KST · 기준 0180677 · [#23](https://github.com/anjihan9058/VS-paint/pull/23) · 생성 2027-01-01 05:04:06 KST

- 웃긴 주제를 137개에서 548개로 확대했다. 191~601번은 키보드 탈출, 숲에서 99밤 버티기, 브레인롯 훔치기, 농장, 패션쇼 등 60초 상황극이다. 기존 제목 26개와 퀴즈 답을 쉽게 바꾸고 뉴비·밀당은 유지했다.
- 저장된 작품은 같은 번호로 바뀐 제목을 사용한다. 191~601번은 [ScenePairs](../src/shared/ScenePairs.luau)에서 관리한다. 좌우 번호는 BotSketches의 1~150번이다. 봇은 주요 소재를 보여 주며 문장의 동작까지 재현하지 않는다.
- StyLua, Selene, Lune 전체 테스트, Rojo 빌드, 릴·기존 상황극 렌더, 아이콘 7개 생성, 칭호 18개 검사와 git diff --check 통과. 공백 제외 601개 제목 고유, 기존 번호별 시간·인원 동일.
- Studio 2인·4인에서 새 주제의 화면 줄바꿈과 봇 공개를 확인하고 광장 퀴즈에서 사람 작품 우선 출제와 힌트를 확인한다. 실기기·실서버 미검증, Roblox 미게시.

## 관리자 입어보기

2027-01-01 05:12:01 KST · `claude/project-thread-txerxs` · [#27](https://github.com/anjihan9058/VS-paint/pull/27)

- 메뉴 → 설정 → 관리자 모드에서 꾸미기를 누르면 바로 입는다. 저장하지 않는 착용은 `LookService.borrow`, 화면은 `AdminController`의 `closet`에 있다.
- Studio에서 아직 실행하지 않았다. 세 종류를 겹쳐 입고 광장 띠로 벗은 뒤, 다시 접속해 사라지는지 본다. 자세한 순서는 [QA](QA.md)에 있다.

## 이전 인수인계

2027-01-01 03:08:42 KST · `claude/project-thread-dabbds` · 기준 `ee86acb`

- 노트북 Studio에서 오늘 만든 기능을 처음 돌리고 찾은 버그를 고쳤다. 내용과 측정값은 [변경 기록](../CHANGELOG.md)에 있다.
- 다음은 실제 휴대폰이다. 퀴즈 답 칸을 눌러 자판을 띄우고, 광장에서 프레임을 본다. 느리면 추천 순위판 두 개(`HallController`)부터 줄인다.
- 글자 크기는 `UI.fit`이 단어 단위로 계산한다. 여러 줄 글자를 새로 만들 때는 `UI.wrap`을 쓴다.

## 휴대폰용 퀴즈 광장

2027-01-01 02:29:18 KST · `claude/project-thread-3e5h3w` · 기준 `2e77518` · [#19](https://github.com/anjihan9058/VS-paint/pull/19)

- 휴대폰에서 [퀴즈 광장](QUIZ.md#퀴즈-광장)의 그림과 글씨를 키웠다. Studio에서 아직 실행하지 않았다. 실제 휴대폰 가로·세로로 답 칸을 눌러 그림과 입력칸이 자판 바로 위에 보이는지 먼저 본다. 위치는 `LobbyLayout.typing`, 자판이 위치를 알려 주지 않을 때의 짐작값은 `QuizBoardController`의 `edge`에 있다.
- 앉았을 때의 거리는 가로는 `QuizPlaza.camera`, 세로는 시야각까지 바꾸는 `QuizPlaza.upright`가 화면 비율로 계산한다. 종이 크기 `board`를 바꾸면 함께 맞춰진다. 일어난 뒤 시야각이 70으로 돌아오는지도 본다.

## 전당과 내 작품 전시장

2027-01-01 02:22:08 KST · `claude/project-thread-b4ts87` · 기준 `c5f2a1f` · [#18](https://github.com/anjihan9058/VS-paint/pull/18)

- [전당의 그림](QUIZ.md#그림을-거는-전당)과 [내 작품 전시장](QUIZ.md#내-작품-전시장)은 Studio에서 아직 실행하지 않았다. 먼저 전당 안의 두 계단으로 2층에 올라가 난간과 천장에 걸리지 않는지, 그림을 누르면 확대되는지 본다. 그다음 작품을 11점 넘게 저장해 둥근 전시장에 두 줄로 걸리는지, 휴대폰 가로·세로에서 아래 띠가 가려지지 않는지 확인한다.
- 그 뒤 전당을 넓히고 주간 1~3등 시상대를 광장 한가운데로 옮겼다. 넓어진 전당과 새 계단, 실제 아바타 동상의 크기와 동작도 Studio에서 아직 보지 못했다. 시상대 자리는 `ExhibitLayout.podium`이다.
- 두 명 이상으로 승인작의 추천, 작가 지급, 신고 후 모두의 화면에서 내려가는지 본다. 순위는 1분에 한 번 다시 읽는다.
- 부품이 약 1,060개 늘었다. 휴대폰에서 느리면 장식만 모은 `GalleryDecor`부터 줄인다. 걷기와 그림 걸기에는 영향이 없다.
- 자리와 크기는 `ExhibitLayout`, 거는 장수와 주기는 `Config.Exhibit`에 있다. 퀴즈 광장과는 겹치지 않으며 테스트가 거리를 확인한다.

## 퀴즈 광장

2027-01-01 02:17:50 KST · `claude/project-thread-3e5h3w` · 기준 `d3e2cb6` · [#15](https://github.com/anjihan9058/VS-paint/pull/15)

- [퀴즈 광장](QUIZ.md#퀴즈-광장)은 Studio에서 아직 실행하지 않았다. 먼저 **다 같이 퀴즈**로 앉아 봇과 한 바퀴를 돈다. 앉을 때 카메라가 종이를 비추고 일어나면 돌아오는지, 앉은 채 상점을 열거나 매칭해도 카메라가 풀리는지 본다. 휴대폰 가로·세로에서 자판이 입력칸을 가리지 않는지도 본다. 그다음 두 명 이상으로 1등 판정, 승인작의 추천, 신고와 작가 지급을 확인한다.
- 자리는 `QuizPlaza`의 좌표 하나로 옮길 수 있다. 땅의 높이와 나무가 비켜서는 범위도 이 값을 따른다.
- 다른 사람이 쓴 글은 어디에도 보내지 않는다. 자유 채팅을 막아 둔 규칙 때문이다. 화면에 띄우려면 Roblox 문자 필터가 먼저 필요하다.

## 드래곤과 운영자 전용 꾸미기

- [새 꾸미기 21종과 운영자 전용 2종](SHOWPIECES.md#드래곤과-새-꾸미기-21종-운영자-전용-2종)을 연결했다. 모양은 `Dragons`, `Kidpieces`, `KidCrests`에 있다. 획득 횟수는 임시 값이며 코인 가격은 별도 작업에서 정한다.
- 운영자 물건은 `Catalog`의 `staff`와 `Economy.owns`가 막는다. `Accounts.refreshRights`가 관리자에게만 권리를 준다.
- **먼저 확인할 것**은 Studio에서 관리자 입어보기로 본 새 의상과 날개, 관리자가 아닌 계정의 상점에 운영자 물건이 없는지, 휴대폰 프레임이다.

## 웃긴 꾸미기와 칭호

2027-01-01 01:56:51 KST · `claude/project-thread-nq6gya` · 기준 `9b7bc4e` · [#17](https://github.com/anjihan9058/VS-paint/pull/17)

- [웃긴 꾸미기와 칭호 17종](SHOWPIECES.md#웃긴-꾸미기-17종)을 상점에 연결했다. 모양은 `Funpieces`와 `FunCrests`, 조건은 `Catalog`, 이름표 높이는 `Wardrobe.height`에 있다.
- **먼저 확인할 것**은 Studio 상점의 의상·화구·오라·칭호 탭, 문어 의상과 비구름을 함께 입은 모습, 휴대폰에서 여러 명이 입었을 때의 프레임이다. 아직 Studio에서 보지 않았다.

## 이전 주관식 퀴즈

2027-01-01 01:53:25 KST · `feat/quiz-stories` · 기준 `0c45ffb` · [#16](https://github.com/anjihan9058/VS-paint/pull/16) · 2027-01-01 01:55:10 KST 생성

- [주관식 퀴즈와 채택](QUIZ.md), [그림 40장](images/story-sketches.png), [실제 모바일 경로](QA.md#주관식과-작가-보상)를 먼저 본다. 이전 4지선다 계약은 끝났다. `Quiz`에는 문항 식별자와 문자열을 보내며 `QuizState`는 초성·단계별 힌트와 판정 결과를 보낸다. 원문 입력은 저장하거나 재전송하지 않는다.
- [제목 판정](../src/server/QuizAnswer.luau)과 [작가 지급](../src/server/QuizCuration.luau)은 서버 전용이다. `SaveArtwork(id, true)`는 사용자가 저장과 출품에 명시적으로 동의했을 때만 쓴다. 관리자는 설정의 퀴즈 심사에서 신고와 대기작을 처리한다. 자동 선별은 내용의 적절성까지 판단하지 못한다.
- [상황극 밑그림](../src/shared/StorySketches.luau)과 [제목](../src/shared/Topics.luau)은 같은 순서로 190번까지 있다. 새 항목은 뒤에만 추가한다. [시간 배정](../src/shared/TopicRules.luau)은 같은 서버에서 두 판 연속 상황극이 없었는지 확인한다. 새 40개는 그리기와 퀴즈 모두 60초다.
- 다음 확인은 비공개 환경에서 실제 2·4인 동의, 신고 후 철회, 오프라인 작가 재접속과 저장 실패 복구, 실기기 한글 조합 입력이다. Git 원본으로만 빌드한다. Roblox에는 게시하지 않았다.

## 이전 그림 퀴즈

[#14](https://github.com/anjihan9058/VS-paint/pull/14) 머지 완료 · `0c45ffb` · 2027-01-01 00:20:36 KST

2027-01-01 00:18:58 KST · `feat/drawing-quiz` · 기준 `2986c1f` · [#14](https://github.com/anjihan9058/VS-paint/pull/14) · 2027-01-01 00:19:59 KST 생성

- [그림 퀴즈](QUIZ.md)와 [모바일 재현 기록](QA.md#그림-퀴즈)을 먼저 본다. 기본 Studio는 메모리 저장이므로 첫 실행에는 봇 문제부터 나온다. 실제 플레이어끼리 저장하고 전원 출품한 작품을 별도 운영자 계정으로 승인한 뒤 제삼자의 광장에서 확인한다.
- 출제 우선순위는 `QuizCatalog`, 출품과 원본 조회는 `QuizPool`, 점수와 보상은 `QuizRules`, 요청 처리는 `QuizService`에 있다. 보상 수치는 공유 `Config.Quiz`에서 조절한다. 클라이언트는 `QuizController`와 `QuizLayout`을 함께 확인한다.
- 별도 테스트 경험에서 2인·4인 동의, 타 서버 철회 후 재출제 방지, 일일 한도와 저장 실패 후 재시도를 확인한다. 실기기와 운영 저장소는 미검증이다. 배포용 빌드는 기본 Rojo 프로젝트만 사용한다. Roblox 게시는 하지 않았다.

## 이전 영상 작업

[#13](https://github.com/anjihan9058/VS-paint/pull/13) 머지 완료 · `2986c1f` · 2026-12-31 23:43:08 KST

2026-12-31 23:40:42 KST · `media/global-gameplay` · 기준 `ce9c77d` · [#13](https://github.com/anjihan9058/VS-paint/pull/13) · 2026-12-31 23:41:42 KST 생성

- [40초 가로 영상과 표지](discovery/README.md)에서 상세 페이지용 파일과 한국어 세로 광고를 구분한다. [재생 검사](../tools/RenderReel.luau)는 Studio와 같은 획으로 네 주제의 합성 결과를 검사한다. 원본은 `dist/global`에 생성되며 배포 장소에는 들어가지 않는다.
- 녹화는 Studio 로컬 가로, 공개 화면의 참여자 영역은 제외했다. 연출된 시점과 실제 다인 플레이를 구분한다. Roblox 게시·동영상 업로드는 하지 않았다. 다음 작업에서 [공식 가이드](https://create.roblox.com/docs/production/publishing/thumbnails#videos)와 적용 대상을 다시 확인한다.

## 직전 게임 변경

2026-12-31 22:06:47 KST · `feat/dance-reveal` · 기준 `ac4f6e3` · [#12](https://github.com/anjihan9058/VS-paint/pull/12) · 2026-12-31 22:18:07 KST 생성

- [세로 광고](discovery/half-draw-dance-ko.mp4)와 [재촬영 절차](discovery/README.md), [무료 꾸미기 17종](SHOWPIECES.md), [작품함과 전당 화면](QA.md#꾸미기와-내-작품)을 확인한다. 광고에 쓴 123번은 2인 전용이다. 150개 주제의 기존 순서와 이름은 유지하고 새 항목은 뒤에 추가한다.
- [검사 명령](../README.md#개발)으로 빌드한다. 칭호 원본을 수정할 때만 `node tools/BakeCrests.mjs`로 10개 파일을 새로 만들고 `--check`로 대조한다. Studio 편집본과 Rojo 산출물의 스크립트 94개가 로컬 코드와 일치했다. 별도 QA 스크립트와 촬영 스크립트는 게임에 넣지 않는다.
- 서버의 기존 통계와 순위로 착용 권한을 결정한다. 저장 형식과 Remote 계약은 유지했다. 이전 버전으로 되돌릴 때도 저장된 작품의 주제 번호 123~150을 해석할 수 있게 [주제표](../src/shared/Topics.luau)를 보존하고 [판정 규칙](../src/shared/TopicRules.luau)과 [봇 밑그림](../src/shared/BotSketches.luau)을 함께 확인한다.
- **먼저 확인할 것**은 저사양 휴대폰에서 12명 이상이 동시에 꾸미기를 켠 상태의 프레임과 메모리, 실제 2인·4인 추천 후 순위 진입·이탈 시의 권한이다. 이번에는 R15 복제 모델과 Studio 메모리로 확인했다. 실판매, Roblox 게시, 광고 업로드와 성과 측정은 진행하지 않았다.

## 앞선 작업 이력

2026-12-31 08:22:35 KST · [게임 소개 자료](discovery/README.md)에서 한영 문구와 공용 이미지 6개를 확인한다. [#7](https://github.com/anjihan9058/VS-paint/pull/7) · 2026-12-31 08:23:45 KST 생성. Roblox에는 아직 적용하지 않았다. 대표 후보 01과 03을 먼저 비교한다.

2026-12-31 03:57:16 KST에 생성한 [새 그림판 PR #6](https://github.com/anjihan9058/VS-paint/pull/6)은 `feat/canvas-studio`에서 작업했다. 기준은 [#3](https://github.com/anjihan9058/VS-paint/pull/3) 반영 후의 `6a39703`이다. 새 작업은 [작업 지침](../AGENTS.md)에 따라 최신 `origin/main`과 열린 PR을 확인하고 시작한다.

- [도구와 화면](../README.md#그림판)이 달라졌다. 개인 128×128, 최대 3개 레이어, 2인 256×128, 4인 256×256이다. 그리기 기능은 전부 무료다. 기존 상품 키는 호환용으로 보존한다.
- 클라이언트·서버·공유 모듈을 함께 반영한다. [명령](ADR/002-protocol.md)과 [저장 형식](ADR/004-storage.md)이 바뀌었다. 과거 P/R과 신규 A/B를 모두 읽으며 저장본은 보이는 층을 합친 결과다. 롤백 시 A/B 읽기 지원을 유지한다.
- [#4](https://github.com/anjihan9058/VS-paint/pull/4)에는 휴대폰 추천 버튼의 글자 배치만 남았다. 지우개·색 고르기·채색 배경 판정은 새 그림판의 처리를 그대로 쓴다. 다음 다중 클라이언트 확인에서 휴대폰 결과 화면의 "추천"이 잘리지 않는지 본다. [#5](https://github.com/anjihan9058/VS-paint/pull/5)의 자동 매칭은 이 그림판 위에 합쳤다. `DrawingPaper`의 미니맵은 혼합 매치의 `filled` 슬롯도 표시하고, `PlayService`는 봇 자리를 `Artist.tile`로 채운다.
- Studio 편집본, 로컬 Rojo 빌드와 [게임 코드 35c726b](https://github.com/anjihan9058/VS-paint/commit/35c726be12a1ec9e59a5f086ed994f11fad17c21)의 스크립트 81개를 대조했다. [로컬 검증](QA.md#새-그림판-studio-검증)은 Studio 메모리 저장소에서 진행했다. Roblox 라이브 게시와 실판매 설정 변경은 하지 않았다. 새 환경에서는 [개발 절차](../README.md#개발)로 빌드한 `dist/HalfDraw.rbxlx`를 연다. `dist/`는 Git 추적에서 제외한다.

## 기능별 시작점

| 작업 | 먼저 볼 파일 | 회귀 확인 |
| --- | --- | --- |
| 종료 후 이동 | [PlayService](../src/server/PlayService.luau), [RoundLock](../src/server/RoundLock.luau), [InputLock](../src/client/InputLock.luau) | 자동 종료, 직접 복귀, 재시작 중 리스폰 뒤 키보드와 조이스틱 이동 |
| 시작 방식과 봇 채우기 | [PlayService](../src/server/PlayService.luau), [QueueService](../src/server/QueueService.luau), [PlazaTown](../src/server/PlazaTown.luau), [GuideController](../src/client/GuideController.luau) | 첫 판 3초, 이후 10초, 포털 걸어 들어가기, 사람 둘 이상과 봇이 섞인 판의 보상과 추천 |
| 로비 배치 | [Island](../src/server/Island.luau)의 자리 목록, [Plaza](../src/server/Plaza.luau), [PlazaArt](../src/server/PlazaArt.luau), [PlazaTown](../src/server/PlazaTown.luau) | 가운데를 비운 채 유지, 첫 화면에서 두 포털이 보이는지, 포털까지 6초 안쪽 |
| 모바일 화면과 도화지 | [LobbyLayout](../src/shared/LobbyLayout.luau), [DrawingLayout](../src/shared/DrawingLayout.luau), [DrawingPaper](../src/client/DrawingPaper.luau), [PaintPanel](../src/client/PaintPanel.luau), [PaintTools](../src/client/PaintTools.luau) | 노치, 종이 끝, 2배 확대와 지도 이동, 도형 미리보기, 대체 렌더러 |
| 편집과 동기화 | [DrawingSession](../src/client/DrawingSession.luau), [Canvas](../src/shared/Canvas.luau), [StrokeValidation](../src/shared/StrokeValidation.luau), [CanvasService](../src/server/CanvasService.luau) | 반투명 획, 레이어 복제·숨김·복원, ACK 유실, 마감 직전의 제출, 흰 여백 없는 그림의 보상 |
| 결과와 저장 | [CanvasMath](../src/shared/CanvasMath.luau), [ColorCodec](../src/shared/ColorCodec.luau), [ResultController](../src/client/ResultController.luau) | 좌우·사분면 접합, 구형 정사각형, 4,096색 경계, 작품 확대 중 자동 복귀 |
| 내 작품 | [CollectionController](../src/client/CollectionController.luau), [ArtworkViewer](../src/client/ArtworkViewer.luau), [LobbyLayout](../src/shared/LobbyLayout.luau) | 빠른 목록 선택 중 이전 응답 무시, 확대 후 닫기, 상세 보기 후 선택 유지, 삭제 취소, 숨긴 작품 제외 |
| 광고 | [촬영 절차](discovery/README.md), [PromoDance](../tools/PromoDance.luau) | Studio Play의 Client에서만 실행. 9.6초 합체와 마지막 게임 이름 확인 |
| 이름 옆 국기 | [Flags](../src/shared/Flags.luau), [CollectionController](../src/client/CollectionController.luau), [PlateController](../src/client/PlateController.luau) | 고르기·바꾸기·떼기, 재접속 뒤 유지, Windows와 휴대폰의 국기 이모지. 접속 위치 조회는 쓰지 않는다 |
| 주제와 난이도 | [Topics](../src/shared/Topics.luau), [TopicRules](../src/shared/TopicRules.luau), [BotSketches](../src/shared/BotSketches.luau), [Config](../src/shared/Config.luau) | 주제는 뒤에만 추가, 주제마다 봇 밑그림, 이름 11자 이하, 난이도와 시계 일치, 2인·4인 전용 주제 |
| 화려한 꾸미기와 칭호 | [설명](SHOWPIECES.md), [Showpieces](../src/shared/Showpieces.luau), [Crests](../src/shared/Crests.luau), [Meshes](../src/client/Meshes.luau) | [상점](../src/client/ShopController.luau)의 8개 탭과 오라 동시 착용, [칭호 로딩](../src/client/Banners.luau)과 이미지 사용 불가 시 기본 표시 확인 |
| 라운드 도전 | [Challenge](../src/shared/Challenge.luau), [MatchService](../src/server/MatchService.luau), [ProfileRules](../src/server/ProfileRules.luau) | 연속 도전 배정, 중복 보상 방지, 봇전 제외, 5회·25회 칭호 |
| 명예의 전당 | [HonorRules](../src/server/HonorRules.luau), [HonorService](../src/server/HonorService.luau), [HallController](../src/client/HallController.luau) | 추천 일일 한도, 주간 전환, TOP 10 권한, Studio 예시와 실제 기록 구분 |

## 다음 검증 순서

1. **Studio 다중 클라이언트**에서 2명과 4명으로 같은 모드를 선택한다. 각자 가장자리까지 색칠하고 다른 사람에게 공개 전 그림이 전달되지 않는지 확인한다. 결과에서 조각 연결과 추천을 확인한다. 한 명이 중간에 나가거나 재시작해도 다른 참가자의 복귀와 이동이 정상인지 확인한다.
2. **실제 모바일 기기**에서 가로 화면의 메뉴·점프·조이스틱 간섭, 화면 가장자리 그리기와 확대 이동을 확인한다. 3개 레이어를 겹치고 24픽셀 획과 채우기, 연속 실행 취소 중 프레임과 메모리를 측정한다. 기존 검증은 iPhone 7, iPhone 17 Pro, iPad Air 5세대 시뮬레이션이었다.
3. **별도 테스트 환경**이 확보되면 서버 두 곳의 주간·누적 순위 반영과 구형·신규 작품 20개 저장 후 재접속 상태를 대조한다. 현재 검증은 Studio 메모리에서 가상 투표자 한 명의 다섯 표 중 세 표만 집계한 결과다. 운영 데이터로 시험하지 않는다.

## 인수인계를 갱신할 때

현재 상태, 마지막으로 확인한 코드, 검증 환경, 미해결 문제와 재현 순서를 갱신한다. 이력은 [CHANGELOG.md](../CHANGELOG.md)에 추가한다. 검증하지 않은 항목은 완료로 표시하지 않는다. PR과 라이브 게시를 구분하고, 로컬 전용 파일에 의존하지 않도록 재현 명령을 남긴다.
