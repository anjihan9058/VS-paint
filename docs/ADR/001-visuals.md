# ADR 001 · 스케치북과 분할 화면

## 결정

연필, 종이 테이프, 이젤, 물감통과 두 색 고양이를 공통 모티프로 쓴다. 짙은 남색 선 #2B2845, 종이 #FFF9EC, 2인 산호색 #FF8266, 4인 민트 #62DDBC, 선택색 #FFD04F, 봇 연보라 #CDB4FF를 사용한다. 밝은 종이에 검은 선을 올려 작은 기기에서도 경계를 읽게 한다. 선택에는 테두리 또는 체크를 병행한다.

- [Piskel](https://www.piskelapp.com/)의 캔버스 중심 배치와 별도 미리보기, [Resprite](https://appadvice.com/app/resprite-pixel-art-studio/1662335989)의 터치 편집 도구 배치를 참고했다. HALF DRAW는 표시 가능한 상대 그림이 없으므로 위치 미니맵에 물음표를 쓴다.
- [Kenney Nature Kit](https://www.kenney.nl/assets/nature-kit)와 [Carl Myhrén의 섬 디오라마](https://sketchfab.com/models/9bc861a647d142fd85355de5c1f3e987)에서 작은 입체 풍경의 수목 밀도, 바닥 단차, 큰 실루엣을 참고했다. 광장은 Part, 표지판과 직접 만든 도형으로 구성한다.
- 모든 아이콘은 자체 픽셀 패턴이다. 파일, 메시, 소스 또는 외부 게임 ID를 가져오지 않는다. 글꼴은 Roblox가 제공하는 나눔고딕(rbxassetid://12187361718)이며 영문 로고에만 Fredoka One을 쓴다. 배경음악은 Roblox가 모든 경험에 허용한 APM 음원 9038622067(광장)과 9047837288(그림판)이고 설정에서 끈다. 색상은 용도별로 고정한다. 상점의 도구와 그림판 아이콘은 448×64 한 장을 공유하고 상점이 닫힐 때 해제한다.

## 모바일 그림판 배치

제공받은 두 영상에서 첫 번째의 중앙 정사각형 종이·색상환·별도 휴지통과 두 번째의 빠른 색 선택·굵기와 불투명도·레이어 목록을 참고했다. 가로형에서 그리는 손이 그림을 가리지 않도록 색과 레이어는 왼쪽, 도구와 완료는 오른쪽에 둔다. 짧은 라운드에 맞춰 기본 팔레트를 먼저 보여 주고, 색상환과 레이어는 같은 자리에서 전환한다. 영상을 게임 파일에 포함하지 않는다.

## 화면과 광장

- 글자 크기는 TextSize로 직접 정한다. TextScaled와 UITextSizeConstraint를 함께 쓰면 실제 클라이언트에서 최소 크기로 줄어드는 것을 확인해 쓰지 않는다. UI.text가 칸 너비에 맞춰 크기를 계산한다.
- 화면 배경은 UI.backdrop으로 상단 바와 노치 뒤까지 채운다. 조작 요소는 CoreUISafeInsets 안에 둔다.
- 섬은 반지름 약 200스터드이고 광장은 반지름 88스터드의 큰 바닥 하나다. 바닥은 두 가지 색이고 가운데에는 포털로 가는 발자국과 큰 물감 자국 몇 개만 둔다. 큰 미술 도구는 가장자리에 무리 지어 둔다. 건물과 소품은 모두 가장자리에 세운다. 자리는 Island의 `floor`, `pads`, `trails`에 모아 둔다. 남쪽에서 출발해 북쪽을 본다. 왼쪽에 2인, 오른쪽에 4인 포털이 있고 정면 계단 위에 명예의 전당이 있다. 산책로는 풍차, 등대와 선착장으로 이어진다. 분수는 왼쪽 앞, 꾸미기 무대는 오른쪽 앞 가장자리에 있다. 출발 지점의 가로 화면에 두 포털, 두 가게의 간판과 명예의 전당이 모두 들어오도록 배치한다.
- 입장할 때 ArrivalController가 광장 조각의 90%와 아바타가 도착할 때까지 덮개를 둔다. 그다음 남동쪽 바다 위에서 아바타 뒤까지 5.5초 동안 날아 내려온다. 처음 온 사람은 첫 판이 늦어지지 않도록 산책로 위에서 시작하는 마지막 구간만 2초 동안 본다. 누르면 남은 구간을 빨리 감고, 판이 시작되면 바로 끝낸다. 20초가 지나면 덮개를 걷는다. 움직임 줄이기를 켰거나 기기가 움직임 줄이기를 요청하면 비행을 건너뛴다.
- 땅은 서버가 시작할 때 Island가 높이 함수로 한 번 만든다. 언덕, 절벽, 해변과 바다가 모두 Terrain이다. 건물 자리는 평평하게 비운다. 풀 흔들림(Decoration)은 스크립트로 켤 수 없어 default.project.json에서 지정한다.
- 파일은 역할로 나눈다. Plaza는 바닥과 분수, PlazaTown은 포털·상점 건물·이젤, PlazaHall은 명예의 전당, PlazaShowcase는 오늘의 꾸미기 무대, PlazaCoast는 풍차·등대·선착장, PlazaProps는 나무와 소품, Build는 공용 도형이다.
- 회전, 물결과 흔들림은 서버가 꼬리표만 붙이고 각 클라이언트의 SceneryController가 광장에 있을 때만 움직인다. 서버와 네트워크에는 움직임 비용이 없다. 설정의 움직임 줄이기를 켜면 멈춘다.
- 이젤에는 봇이 그린 예시 그림이 돌아가며 나온다. 클라이언트에서만 그리며 다른 사용자의 작품은 표시하지 않는다. 이 때문에 BotArtist와 BotSketches를 shared에 둔다.
- 조명 기술(Future)과 새 채팅 버전은 스크립트로 바꿀 수 없으므로 default.project.json에서 지정한다. 플레이어 목록과 배낭은 HUD를 가려 끈다. 채팅 창은 로비에서만 켜고, 휴대폰에서는 접힌 채로 시작한다.

## 의상과 이름표

- 의상, 화구, 발자국과 이름표는 서버가 플레이어 속성(Outfit, Gear, Trail, Title, Plate, Rank)만 정하고, 모양은 각 클라이언트가 Part로 만든다. 캐릭터 원본을 바꾸지 않으므로 벗으면 원래 아바타로 돌아온다. 모양은 Wardrobe, 입히고 벗기기는 Dress, 날갯짓 같은 움직임은 CostumeController가 맡는다.
- 상점, 구경하기 카드와 착용 미리보기는 ViewportFrame 안에 내 아바타의 사본을 세워 보여 준다. 아바타를 복사할 수 없으면 마네킹을 쓴다.
- 오늘의 꾸미기 무대는 한국 시간 0시에 상품 3개를 바꾼다. 특별 의상, 특별 화구, 코인 상품이 하나씩 들어간다. 정한 순서대로 돌며 남은 시간을 재촉하는 문구는 쓰지 않는다.
- 입어보기는 속성만 25초 동안 바꾼다. 같은 상품은 5분에 한 번이고 추천·순위로 얻는 상품은 빌릴 수 없다.
- 입체파 화가 의상은 조각난 얼굴과 줄무늬 셔츠를 직접 디자인한 것이다. 특정 화가의 이름, 얼굴과 작품을 쓰지 않는다. [피카소의 이름과 초상](https://www.picasso.fr/en/rights-what-are-the-rights-of-the-succession-picasso)은 권리자의 서면 허가가 있어야 상업적으로 쓸 수 있다.

## 캔버스

가로 화면은 왼쪽에 색·레이어, 오른쪽에 시간·도전·도구·완료를 모은다. 종이는 정사각형이다. Roblox 버튼이 없는 상단 여유 공간도 이용한다. 좁고 긴 창의 도구 막대는 아래로 이동한다. 색상환은 HSV 원판과 세로 밝기 막대이며 대체 모드에서 직사각형 색상·채도 그라데이션을 쓴다. 레이어 미리보기의 격자와 그리기 안내선은 그림에 포함되지 않는다.

[EditableImage](https://create.roblox.com/docs/reference/engine/classes/EditableImage)와 [AssetService](https://create.roblox.com/docs/reference/engine/classes/AssetService) 문서를 기준으로 빈 이미지를 생성하고 Content.fromObject와 WritePixelsBuffer를 사용한다. RGBA 채널 순서와 255 불투명도를 사용하며 가장 가까운 픽셀로 확대한다. [ResamplerMode](https://create.roblox.com/docs/reference/engine/enums/ResamplerMode)

메모리 부족, nil 반환 또는 예외 시 인접 색을 가로 및 세로로 합쳐 최대 1,024개 Frame으로 표시한다. 복잡한 이미지는 표시용 샘플 간격을 2배씩 늘린다. 세부점이 미리보기에서 사라질 수 있다. 서버가 각 128×128 레이어 묶음을 흰 바탕에 합친 후 2인은 256×128, 4인은 256×256으로 저장한다. 구형 그림과 봇 스케치에서는 ID 1이 흰색이다. 사용자에게 축소 표시를 안내한다. 픽셀 프레임마다 새 객체를 만들지 않고 기존 풀을 재사용한다.

[ScreenGui](https://create.roblox.com/docs/reference/engine/classes/ScreenGui)와 [GuiBase2d](https://create.roblox.com/docs/reference/engine/classes/GuiBase2d)의 CoreUISafeInsets 좌표를 따른다. InputObject.Position에서 AbsolutePosition만 뺀다. 같은 상단 여백을 두 번 보정하지 않는다.

## 출시 전 확인

게시된 경험에서는 기본적으로 이미지 API가 제한된다. Creator Dashboard의 Configure → Settings → Enable Mesh / Image APIs 또는 Studio의 보안 설정을 검토한다. 실제 계정의 사용 자격, 승인, API 약관, 메모리 예산, 가로·세로 전환, 장치별 표본화와 저사양 성능은 미확인이다. 렌더러 대체 동작도 실제 기기에서 확인한다. 지형의 풀, 구름, 빛 번짐, 시상대 아바타의 동작, 실제 아바타에 입힌 의상과 발자국은 Studio 실행으로 확인한다.
