# ADR 005 · 패스, 칭호와 운영 권한

## 설정과 판매

서버 설정은 [ServerConfig.luau](../../src/server/ServerConfig.luau)에서 관리한다. 기본값은 모든 상품 ID가 0이고 실판매가 꺼져 있다. 인증 쿠키, API 키 또는 판매자 비밀번호는 넣지 않는다.

1. 소유자가 Studio에서 테스트 경험을 비공개로 게시하고 [Creator Dashboard](https://create.roblox.com/dashboard/creations)에서 Universe ID를 확인한다. Place ID나 그룹 ID와 구분한다.
2. 해당 경험의 Monetization → Passes에서 상품을 만든다. 저장소 루트에서 `node tools/PassIcons.mjs`를 실행하면 `dist/passes`에 자체 제작 512×512 PNG가 생성된다. 각 상품에 맞는 아이콘을 올리고 판매와 기본 가격을 설정한 뒤 패스의 Copy Asset ID를 복사한다.
3. 아래 키에 ID를 연결한다. 필요하지 않은 패스는 0으로 둔다. 같은 ID를 여러 키에 재사용하지 않는다. 아티스트 팩 전용 칭호는 같은 artist 키를 내부에서 공유한다.
4. 실험용 경험의 UniverseId와 패스 소유 경험이 일치하는지 대시보드에서 확인한다. 실제 권한을 검증할 때만 LiveCommerce를 켠다. 매칭을 여는 FreeFormReviewed 설정은 독립적이다. 그룹 경험은 운영자 개인 UserId를 AdminUserIds에 명시한다.
5. Studio 또는 검증된 비공개 환경에서 미보유, 취소, 보유, 재접속, 갱신 실패를 확인한다. 실제 통화가 쓰이는 구매는 소유자 승인 아래 별도 진행한다. 테스트 전후 설정 스냅샷을 보관한다.

| 서버 키와 PNG 파일명 | 상품 | 초기 실험가 |
|---|---|---|
| fine | 정밀 픽셀 · 1px 펜과 지우개 | 49 |
| paint | 프리미엄 페인트 · 12색과 마름모 펜 | 79 |
| artist | 두 도구 및 아티스트 칭호 | 149 |
| titleComet | 별을 찍는 손 칭호 | 39 제안 |
| paperPeach | 복숭아 우유 그림판 | 49 제안 |
| nameLagoon | 푸른 산호 광장 이름표 | 59 제안 |
| frameStar | 별사탕 개인 액자 | 39 제안 |

## 권한과 결제

[Roblox 패스 문서](https://create.roblox.com/docs/production/monetization/passes)는 2026년 5월 30일부터 다른 경험의 패스 판매를 제한한다. 이 프로젝트는 해당 경험에서 설정한 패스만 사용한다. 코드가 입력받은 패스의 원본 경험을 역으로 조회하는 기능은 없다. 올바른 소유 경험을 대시보드에서 확인한다.

[MarketplaceService](https://create.roblox.com/docs/reference/engine/classes/MarketplaceService)의 GetProductInfoAsync로 클라이언트가 개인별 가격과 판매 상태를 읽는다. 서버는 카탈로그에 등록된 상품 키만 받고 진열 여부, 소유권과 판매 상태를 검사한 뒤 PromptGamePassPurchase를 호출한다. ID 미지정, 중복 ID, 잘못된 UniverseId 또는 꺼진 판매에서는 새 결제 창을 열지 않는다. 실제 가격은 결제 창이 기준이다.

PromptGamePassPurchaseFinished는 재조회 계기다. 서버의 UserOwnsGamePassAsync 결과로 사용 가능 여부를 결정한다. 무료 체험도 일시적으로 true일 수 있으므로 프로필에 패스 권한을 영구 저장하지 않는다. 재접속, 캐릭터 생성, 큐 참가, 상점 열기, 구매 후와 착용 시 다시 읽는다. 한 매치에는 참가 시 확인한 권한을 고정한다. 장시간 큐 또는 체험 종료 시점의 변경은 다음 조회까지 지연될 수 있다. 구매 분석 이벤트는 GetPassOwnershipAsync의 Owned가 확인될 때만 기록한다. 이 API가 없는 환경에서는 구매 분석이 누락될 수 있다. 환불, 기간 만료와 가격 최적화는 실제 경험에서 확인한다.

## 운영자 동선

설정 → 관리자 모드 → 상품 관리에서 이름을 고른다. 등록된 칭호와 스킨의 진열, 코인 가격, 사용자별 수동 지급 및 회수를 지원한다. UserId와 상품명을 재확인하고 적용한다. 변경 기록 탭은 상점 변경 이력을 보여 준다. 수동 지급은 대상 프로필에 최근 60건을 기록한다. 신규 문구 및 스킨은 Catalog와 해당 렌더러의 검토된 변경으로 추가한다. 자유 텍스트 칭호를 받지 않는다.

개인 소유 경험의 소유자와 서버 허용 목록에만 운영 메뉴가 열린다. 그룹 소유 경험에서 그룹 ID를 개인 ID로 사용하지 않는다. StudioAdmin은 Studio 한정으로 가상 플레이어 -1과 게시 전 양수 ID 개발자를 허용한다. 실제 서버에서는 무시한다. 운영자 지급은 Roblox 패스 구매 이력을 생성하지 않고 수동 지급분 회수는 유료 소유권, 코인 해금과 업적을 지우지 않는다.

진열 해제는 게임 내부 신규 노출만 끈다. 패스 가격·실제 판매 중지, 체험과 환불은 Creator Dashboard에서 처리한다. 판매를 멈출 때는 진열과 대시보드 판매를 끈다. LiveCommerce를 꺼도 UniverseId와 PassIds를 유지하면 기존 구매자의 소유권 조회는 계속된다. 기존 소유자의 권한과 코인 차감 기능을 테스트한다.
