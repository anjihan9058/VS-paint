# HALF DRAW 코드 검토 순서

초기 MVP는 한 기능 브랜치에서 HD-001부터 HD-012까지 커밋 순서로 검토합니다. HD-013부터는 그 위에 쌓은 품질 PR의 범위입니다. 각 단계에는 앞 단계의 변경이 포함됩니다. 서버와 클라이언트의 Bootstrap은 HD-010에서 연결되므로 플레이테스트는 그 이후의 빌드에서 진행합니다.

PR의 Commits 탭에서 각 HD 번호를 선택하면 해당 범위의 변경만 볼 수 있습니다. 로컬에서는 [개발 명령](../README.md#개발)으로 포맷, 린트, 테스트, 장소 빌드를 재현합니다. Studio와 실제 기기의 검증 범위는 [QA](QA.md)에 기록합니다.

## HD-001 · Rojo와 공통 계약

- [.editorconfig](../.editorconfig)
- [.gitattributes](../.gitattributes)
- [.github/ci.yml](../.github/ci.yml)
- [.github/pull_request_template.md](../.github/pull_request_template.md)
- [.gitignore](../.gitignore)
- [README.md](../README.md)
- [aftman.toml](../aftman.toml)
- [default.project.json](../default.project.json)
- [docs/MASTER_SPEC.md](MASTER_SPEC.md)
- [halfdraw.yml](../halfdraw.yml)
- [selene.toml](../selene.toml)
- [src/client/.gitkeep](../src/client/.gitkeep)
- [src/server/ServerConfig.luau](../src/server/ServerConfig.luau)
- [src/shared/Config.luau](../src/shared/Config.luau)
- [src/shared/NetContracts.luau](../src/shared/NetContracts.luau)
- [src/shared/Topics.luau](../src/shared/Topics.luau)
- [src/shared/Types.luau](../src/shared/Types.luau)
- [stylua.toml](../stylua.toml)
- [tests/Config.spec.luau](../tests/Config.spec.luau)
- [tests/run.luau](../tests/run.luau)

## HD-002 · 좌표와 렌더러

- [docs/ADR/001-visuals.md](ADR/001-visuals.md)
- [src/client/CanvasRenderer.luau](../src/client/CanvasRenderer.luau)
- [src/shared/CanvasMath.luau](../src/shared/CanvasMath.luau)
- [src/shared/Palette.luau](../src/shared/Palette.luau)
- [tests/CanvasMath.spec.luau](../tests/CanvasMath.spec.luau)

## HD-003 · 광장과 HUD

- [src/client/InputLock.luau](../src/client/InputLock.luau)
- [src/client/LobbyController.luau](../src/client/LobbyController.luau)
- [src/client/Marks.luau](../src/client/Marks.luau)
- [src/client/UI.luau](../src/client/UI.luau)
- [src/server/Plaza.luau](../src/server/Plaza.luau)

## HD-004 · 대기열과 시간 전이

- [src/server/Analytics.luau](../src/server/Analytics.luau)
- [src/server/MatchService.luau](../src/server/MatchService.luau)
- [src/server/Network.luau](../src/server/Network.luau)
- [src/server/QueueService.luau](../src/server/QueueService.luau)
- [tests/MatchState.spec.luau](../tests/MatchState.spec.luau)

## HD-005 · 그림 도구와 배치

- [src/client/DrawingController.luau](../src/client/DrawingController.luau)
- [src/shared/Canvas.luau](../src/shared/Canvas.luau)
- [src/shared/DrawingLayout.luau](../src/shared/DrawingLayout.luau)
- [tests/Canvas.spec.luau](../tests/Canvas.spec.luau)
- [tests/Layout.spec.luau](../tests/Layout.spec.luau)

## HD-006 · 서버 검증과 동기화

- [docs/ADR/002-protocol.md](ADR/002-protocol.md)
- [src/client/DrawingSession.luau](../src/client/DrawingSession.luau)
- [src/server/CanvasService.luau](../src/server/CanvasService.luau)
- [src/shared/StrokeValidation.luau](../src/shared/StrokeValidation.luau)
- [tests/StrokeValidation.spec.luau](../tests/StrokeValidation.spec.luau)
- [tests/Sync.spec.luau](../tests/Sync.spec.luau)

## HD-007 · 결과 합성과 재매칭

- [src/client/ResultController.luau](../src/client/ResultController.luau)
- [src/server/PlayService.luau](../src/server/PlayService.luau)
- [src/shared/ArtworkCodec.luau](../src/shared/ArtworkCodec.luau)
- [tests/ArtworkCodec.spec.luau](../tests/ArtworkCodec.spec.luau)
- [tests/Composition.spec.luau](../tests/Composition.spec.luau)

## HD-008 · 신고와 권한

- [docs/ADR/003-safety.md](ADR/003-safety.md)
- [src/server/AdminAccess.luau](../src/server/AdminAccess.luau)
- [src/server/ModerationRules.luau](../src/server/ModerationRules.luau)
- [src/server/ModerationService.luau](../src/server/ModerationService.luau)
- [src/server/RoleRules.luau](../src/server/RoleRules.luau)
- [src/server/Storage.luau](../src/server/Storage.luau)
- [tests/Moderation.spec.luau](../tests/Moderation.spec.luau)
- [tests/Roles.spec.luau](../tests/Roles.spec.luau)

## HD-009 · 개인 작품함

- [docs/ADR/004-storage.md](ADR/004-storage.md)
- [src/server/ProfileRules.luau](../src/server/ProfileRules.luau)
- [src/server/ProfileService.luau](../src/server/ProfileService.luau)
- [tests/Profile.spec.luau](../tests/Profile.spec.luau)

## HD-010 · 상점과 관리자 모드

- [docs/ADR/005-commerce.md](ADR/005-commerce.md)
- [src/client/AdminController.luau](../src/client/AdminController.luau)
- [src/client/Bootstrap.client.luau](../src/client/Bootstrap.client.luau)
- [src/client/CollectionController.luau](../src/client/CollectionController.luau)
- [src/client/PassArt.luau](../src/client/PassArt.luau)
- [src/client/ShopController.luau](../src/client/ShopController.luau)
- [src/server/Accounts.luau](../src/server/Accounts.luau)
- [src/server/AdminService.luau](../src/server/AdminService.luau)
- [src/server/Bootstrap.server.luau](../src/server/Bootstrap.server.luau)
- [src/server/Economy.luau](../src/server/Economy.luau)
- [src/server/MonetizationService.luau](../src/server/MonetizationService.luau)
- [src/server/Operations.luau](../src/server/Operations.luau)
- [src/shared/Catalog.luau](../src/shared/Catalog.luau)
- [tests/Economy.spec.luau](../tests/Economy.spec.luau)
- [tools/PassIcons.mjs](../tools/PassIcons.mjs)

## HD-011 · 테스트와 브라우저 체험판

- [docs/Preview.html](Preview.html)
- [docs/QA.md](QA.md)
- [docs/images/drawing.png](images/drawing.png)
- [docs/images/mobile.png](images/mobile.png)
- [docs/images/plaza.png](images/plaza.png)
- [docs/images/result.png](images/result.png)
- [tests/ConcurrentMatches.spec.luau](../tests/ConcurrentMatches.spec.luau)
- [tests/StudioSmoke.luau](../tests/StudioSmoke.luau)

## HD-012 · 검토와 배포 문서

- [docs/PR_MAP.md](PR_MAP.md)
- [docs/RELEASE.md](RELEASE.md)
- [docs/STATUS.md](STATUS.md)

## HD-013 · 봇 대전

- [src/shared/BotArtist.luau](../src/shared/BotArtist.luau)
- [src/shared/BotSketches.luau](../src/shared/BotSketches.luau)
- [tests/Bots.spec.luau](../tests/Bots.spec.luau)

## HD-014 · 섬 광장과 명예의 전당

- [docs/images/arrival.jpg](images/arrival.jpg)
- [docs/images/island.jpg](images/island.jpg)
- [src/client/ArrivalController.luau](../src/client/ArrivalController.luau)
- [src/client/Effects.luau](../src/client/Effects.luau)
- [src/client/GalleryController.luau](../src/client/GalleryController.luau)
- [src/client/HallController.luau](../src/client/HallController.luau)
- [src/client/SceneryController.luau](../src/client/SceneryController.luau)
- [src/client/Sound.luau](../src/client/Sound.luau)
- [src/server/Build.luau](../src/server/Build.luau)
- [src/server/Island.luau](../src/server/Island.luau)
- [src/server/PlazaCoast.luau](../src/server/PlazaCoast.luau)
- [src/server/PlazaHall.luau](../src/server/PlazaHall.luau)
- [src/server/PlazaProps.luau](../src/server/PlazaProps.luau)
- [src/server/PlazaTown.luau](../src/server/PlazaTown.luau)

## HD-015 · 추천과 순위

- [src/server/HonorRules.luau](../src/server/HonorRules.luau)
- [src/server/HonorService.luau](../src/server/HonorService.luau)
- [tests/Honor.spec.luau](../tests/Honor.spec.luau)

## HD-016 · 의상, 입어보기와 진열

- [docs/images/passes](images/passes)
- [docs/images/shop.jpg](images/shop.jpg)
- [src/client/CostumeController.luau](../src/client/CostumeController.luau)
- [src/client/Dress.luau](../src/client/Dress.luau)
- [src/client/PeekController.luau](../src/client/PeekController.luau)
- [src/client/PlateController.luau](../src/client/PlateController.luau)
- [src/client/Plates.luau](../src/client/Plates.luau)
- [src/client/Stage.luau](../src/client/Stage.luau)
- [src/client/TrailController.luau](../src/client/TrailController.luau)
- [src/server/LookService.luau](../src/server/LookService.luau)
- [src/server/PlazaShowcase.luau](../src/server/PlazaShowcase.luau)
- [src/shared/Wardrobe.luau](../src/shared/Wardrobe.luau)

## HD-017 · 그림책 화면과 오늘의 미션

- [src/client/UI.luau](../src/client/UI.luau)
- [src/client/LobbyController.luau](../src/client/LobbyController.luau)
- [src/client/MissionController.luau](../src/client/MissionController.luau)
- [src/client/Wipe.luau](../src/client/Wipe.luau)
- [src/server/MissionRules.luau](../src/server/MissionRules.luau)
- [src/shared/Missions.luau](../src/shared/Missions.luau)
- [tests/Missions.spec.luau](../tests/Missions.spec.luau)
- [docs/images/storybook.png](images/storybook.png)
