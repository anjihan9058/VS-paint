# 화려한 꾸미기 시안

의상 3벌(`galaxy`, `dragon`, `crystal`)과 날개, 몸 주위 효과 3개, 칭호 그림 8개의 시안이다. 작업은 2026-12-31에 멈췄고 `main`에 합치지 않았다. 필요한 부분만 가져다 써도 된다. 외부 에셋 없이 모두 코드로 만든다.

## 파일

- `src/shared/Sculpt.luau`, `Showpieces.luau`: 곡면을 만드는 도구와 의상, 날개, 효과의 모양.
- `src/shared/Stencil.luau`, `Crests.luau`: 그림을 그리는 도구와 칭호 8개.
- `src/shared/ShowBlocks.luau`: 메시를 만들 수 없는 게임에서 대신 쓰는 단순한 모양.
- `src/client/Meshes.luau`, `Sparks.luau`, `Banners.luau`: 메시, 입자와 궤적, 칭호를 화면에 붙인다.
- `Dress`, `CostumeController`, `PlateController`, `Wardrobe`: 위 모듈을 쓰도록 고친 기존 파일.

## 쓰는 방법

플레이어 속성 `Outfit`, `Gear`(`galaxyWings` 등), `Aura`(`pencilAura`, `swirlAura`, `haloAura`)에 이름을 넣으면 보인다. 칭호는 `Crests.all`의 이름으로 `Catalog`에 항목을 만들어야 `Title`에서 보인다. 게시한 게임에서는 Mesh / Image API 허용이 필요하다.

## 연결하지 않은 것

상점 목록, 가격, 획득 조건, `Aura`의 서버 저장과 상점 미리보기.

## 확인한 것과 남은 것

- 첫 메시 버전(커밋 a43a7e4)을 Studio(R15)에서 확인했고 스크립트 오류는 없었다.
- 그 버전은 12명이 의상, 날개, 효과를 모두 입었을 때 평균 프레임 시간이 21.0ms에서 38.7ms로 늘었다. 노트북에서 한 번 잰 값이다.
- 그 뒤 고친 것(먼 사람의 부품 줄이기, Motor6D 움직임, 긴 다리와 관절에 맞추기, 빛 줄이기, 칭호 글자색)은 Studio에서 확인하지 않았다. 실제 휴대폰에서도 재지 않았다.
