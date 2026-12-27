# ADR 001 · 스케치북과 분할 화면

## 결정

연필, 종이 테이프, 이젤, 물감통과 두 색 고양이를 공통 모티프로 쓴다. 짙은 남색 선 #2B2845, 종이 #FFF9EC, 2인 산호색 #FF8266, 4인 민트 #62DDBC, 선택색 #FFD04F, 봇 연보라 #CDB4FF를 사용한다. 밝은 종이에 검은 선을 올려 작은 기기에서도 경계를 읽게 한다. 선택에는 테두리 또는 체크를 병행한다.

- [Piskel](https://www.piskelapp.com/)의 캔버스 중심 배치와 별도 미리보기, [Resprite](https://appadvice.com/app/resprite-pixel-art-studio/1662335989)의 터치 편집 도구 배치를 참고했다. HALF DRAW는 표시 가능한 상대 그림이 없으므로 위치 미니맵에 물음표를 쓴다.
- [Kenney Nature Kit](https://www.kenney.nl/assets/nature-kit)와 [Carl Myhrén의 섬 디오라마](https://sketchfab.com/models/9bc861a647d142fd85355de5c1f3e987)에서 작은 입체 풍경의 수목 밀도, 바닥 단차, 큰 실루엣을 참고했다. 광장은 Part, 표지판과 직접 만든 도형으로 구성한다.
- 모든 아이콘은 자체 픽셀 패턴이다. 파일, 메시, 소스 또는 외부 게임 ID를 가져오지 않는다. 글꼴은 Roblox가 제공하는 나눔고딕(rbxassetid://12187361718)이며 영문 로고에만 Fredoka One을 쓴다. 배경음악은 Roblox가 모든 경험에 허용한 APM 음원 9038622067(광장)과 9047837288(그림판)이고 설정에서 끈다. 색상은 용도별로 고정한다. 상점의 7종 아이콘은 448×64 한 장을 공유하고 상점이 닫힐 때 해제한다.

## 화면과 광장

- 글자 크기는 TextSize로 직접 정한다. TextScaled와 UITextSizeConstraint를 함께 쓰면 실제 클라이언트에서 최소 크기로 줄어드는 것을 확인해 쓰지 않는다. UI.text가 칸 너비에 맞춰 크기를 계산한다.
- 화면 배경은 UI.backdrop으로 상단 바와 노치 뒤까지 채운다. 조작 요소는 CoreUISafeInsets 안에 둔다.
- 광장은 반지름 50스터드다. 출발 지점에서 2인과 4인 포털, 봇, 내 작품, 상점이 한 화면에 들어온다. Plaza는 배치, PlazaProps는 소품, Build는 도형을 맡는다. 바다는 Terrain 물을 쓴다.
- 이젤에는 봇이 그린 예시 그림이 돌아가며 나온다. 클라이언트에서만 그리며 다른 사용자의 작품은 표시하지 않는다. 이 때문에 BotArtist와 BotSketches를 shared에 둔다.
- 조명 기술(Future)과 새 채팅 버전은 스크립트로 바꿀 수 없으므로 default.project.json에서 지정한다. 채팅 창, 플레이어 목록과 배낭은 HUD를 가려 끈다.

## 캔버스

[EditableImage](https://create.roblox.com/docs/reference/engine/classes/EditableImage)와 [AssetService](https://create.roblox.com/docs/reference/engine/classes/AssetService) 문서를 기준으로 빈 이미지를 생성하고 Content.fromObject와 WritePixelsBuffer를 사용한다. RGBA 채널 순서와 255 불투명도를 사용하며 가장 가까운 픽셀로 확대한다. [ResamplerMode](https://create.roblox.com/docs/reference/engine/enums/ResamplerMode)

메모리 부족, nil 반환 또는 예외 시 인접 색을 가로 및 세로로 합쳐 최대 1,024개 Frame으로 표시한다. 복잡한 이미지는 표시용 샘플 간격을 2 또는 4로 늘린다. 세부점이 미리보기에서 사라질 수 있다. 서버 합성이나 저장은 128×128 원본이다. 기본 배경 ID는 1이다. 사용자에게 축소 표시를 안내한다. 픽셀 프레임마다 새 객체를 만들지 않고 기존 풀을 재사용한다.

[ScreenGui](https://create.roblox.com/docs/reference/engine/classes/ScreenGui)와 [GuiBase2d](https://create.roblox.com/docs/reference/engine/classes/GuiBase2d)의 CoreUISafeInsets 좌표를 따른다. InputObject.Position에서 AbsolutePosition만 뺀다. 같은 상단 여백을 두 번 보정하지 않는다.

## 출시 전 확인

게시된 경험에서는 기본적으로 이미지 API가 제한된다. Creator Dashboard의 Configure → Settings → Enable Mesh / Image APIs 또는 Studio의 보안 설정을 검토한다. 실제 계정의 사용 자격, 승인, API 약관, 메모리 예산, 가로·세로 전환, 장치별 표본화와 저사양 성능은 미확인이다. 렌더러 대체 동작도 실제 기기에서 확인한다.
