# ADR 004 · 개인 작품과 프로필 저장

[Roblox Data Stores](https://create.roblox.com/docs/cloud-services/data-stores), [용량과 요청 한도](https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits), [캐시 선택](https://create.roblox.com/docs/reference/engine/classes/DataStoreGetOptions) 및 [키 나열](https://create.roblox.com/docs/reference/engine/classes/DataStore)을 기준으로 한다.

| 키 | 데이터 | 수명 |
|---|---|---|
| u/사용자ID | 버전, revision, 코인, 통계, 구매 외형, 지급분, 착용 선택, 차단, 작품 20개, 최근 지급 기록 | 사용자 삭제 또는 운영상 삭제 시까지 |
| r/작품ID | 신고 대상별 슬롯, 사유, 참여자, 압축 그림 | 처리 시 제거, 대기 30일 뒤 숨김 처리 대상 |
| h/작품ID | 영구 숨김 여부 | 차단 유지 중. 픽셀 없음 |
| shop/v1 | 진열 여부, 코인 가격, 최근 변경 100건, revision | 변경 시 갱신 |

서버 전용 HalfDraw_v1을 사용한다. Studio 기본값은 메모리 저장이다. 별도 비공개 테스트 경험에서만 StudioDataStore를 켜고 Studio API Services 접근을 허용한다. Studio 쓰기는 HalfDraw_Studio_v1로 분리한다. 운영 중인 경험의 데이터를 테스트에 쓰지 않는다.

작품은 프로필과 원자적으로 저장하는 독립 구조체다. 최대 20개라는 MVP 제한 아래 별도의 색인과 본문 간 불일치를 피한다. 원본은 배경을 포함한 1~36 팔레트 ID이며 16,384개다. R 접두사는 1~62 길이와 색상 한 쌍, P 접두사는 픽셀당 출력 가능한 ASCII 문자 하나다. 짧은 쪽만 선택한다. 최악의 경우 그림 한 장 16,385바이트, 20장 327,700바이트다. JSON 인코딩의 이스케이프와 메타데이터, 기타 필드는 별도다. 데이터를 읽을 때 범위, 길이와 총 픽셀 수를 검증한다.

UpdateAsync 변환은 최신 값을 다루고 대기하지 않는다. 지급은 최근 32개 매치 ID로 중복을 막는다. 구매는 해금 여부를 확인하고 코인 차감도 그 갱신 안에서 처리한다. 중복 저장은 같은 작품 ID를 기준으로 판단한다. 개별 요청은 최대 3회 재시도한다. 읽기 실패 또는 지원하지 않는 프로필 버전이면 기본값으로 덮어쓰지 않는다. 최신 revision만 현재 서버 캐시에 반영한다. 저장 실패 시 UI로 안내한다. 서버 종료 시 진행 중인 요청을 최대 24초 기다린다.

프로필 크기가 커지면 완성 보상에도 전체 보관함 쓰기 비용이 발생한다. 실제 요청 예산, 24인 동시 종료 버스트, 인코딩 크기와 큐 지연을 별도 경험에서 측정한다. 더 많은 보관이 필요하면 작품 단독 키, 사용자별 목록과 실패 복구 절차를 도입한다. 같은 이용자가 다른 서버로 이동하면 다시 로드한다. 오프라인 지급 대상이 이미 다른 서버에서 활동 중인 경우 그 서버의 다음 프로필 재조회 또는 재접속 시 반영된다.

[계정 삭제 요청](https://create.roblox.com/docs/production/publishing/RTBF-and-creators)은 고정 사용자 키의 자동 삭제 템플릿과 다른 사용자 작품에 포함된 참여 기록의 별도 확인을 조합해야 한다. 템플릿, 웹훅 또는 외부 운영 시스템은 이 프로젝트에서 자동 등록하지 않는다.
