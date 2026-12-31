# 화려한 꾸미기와 칭호

의상 3벌(`galaxy`, `dragon`, `crystal`)과 날개, 몸 주위 효과 3개, 칭호 그림 8개이다. 외부 에셋 없이 모두 코드로 만든다. 상점과 획득 조건에 연결하기 전까지는 게임에 나타나지 않는다. 연결은 꾸미기 담당자가 이어서 한다.

## 파일

- `src/shared/Sculpt.luau`, `Showpieces.luau`: 곡면을 만드는 도구와 의상, 날개, 효과의 모양.
- `src/shared/Stencil.luau`, `Crests.luau`: 그림을 그리는 도구와 칭호 8개.
- `src/shared/ShowBlocks.luau`: 메시를 만들 수 없는 게임에서 대신 쓰는 단순한 모양.
- `src/client/Meshes.luau`, `Sparks.luau`, `Banners.luau`: 메시, 입자와 궤적, 칭호를 화면에 붙인다.
- `Dress`, `CostumeController`, `PlateController`, `Wardrobe`: 위 모듈을 쓰도록 고친 기존 파일.

## 연결하는 방법

1. **의상과 날개** `Catalog`의 items에 아래 이름을 `id`로 하는 항목을 넣는다. `kind`는 의상이 `outfit`, 날개가 `gear`이다. 장착하면 서버의 `LookService`가 `Outfit`, `Gear` 속성으로 알리고, 각 기기가 옷을 만들어 입힌다.
   - 의상: `galaxy`, `dragon`, `crystal`
   - 날개: `galaxyWings`, `dragonWings`, `crystalWings`
2. **칭호** `kind = "title"`이고 `id`가 `Crests.all`의 이름인 항목을 넣는다. 그림이 준비될 때까지는 기존 알약 모양이 보인다.
   - `eraserThief` 지우개 도둑, `footArt` 발로 그린 명작, `galaxyTitle` 은하수 화가, `dragonTitle` 물감 드래곤
   - `crystalTitle` 수정 붓, `heartTitle` 심장을 훔친 그림, `squadTitle` 4인방의 전설, `legendTitle` 전설의 반쪽
3. **몸 주위 효과** `pencilAura`, `swirlAura`, `haloAura`는 새 종류라서 `Catalog.kinds`, `names`, `worn`(예: `aura = "Aura"`)과 상점 탭에 종류부터 추가해야 한다. 화면 쪽은 이미 `Aura` 속성을 읽는다.
4. **상점 미리보기** `Stage`는 아직 단순한 모양(`ShowBlocks`)과 기존 칭호 알약으로 그린다. 그림대로 보이려면 `Meshes.prepare`와 `Banners`를 쓰도록 바꿔야 한다.
5. **게시한 게임** 경험 설정에서 Mesh / Image API를 허용해야 한다. 허용하지 않으면 단순한 모양과 알약으로 보인다.

Studio에서 잠깐 보려면 플레이 중 클라이언트에서 `game.Players.LocalPlayer:SetAttribute("Outfit", "dragon")`처럼 속성을 넣는다. 칭호는 `Catalog` 항목이 있어야 보인다.

## 확인한 것과 남은 것

- 첫 메시 버전(커밋 a43a7e4)을 Studio(R15)에서 확인했고 스크립트 오류는 없었다.
- 그 버전은 12명이 의상, 날개, 효과를 모두 입었을 때 평균 프레임 시간이 21.0ms에서 38.7ms로 늘었다. 노트북에서 한 번 잰 값이다.
- 그 뒤 고친 것(먼 사람의 부품 줄이기, Motor6D 움직임, 긴 다리와 관절에 맞추기, 빛 줄이기, 칭호 글자색)은 Studio에서 확인하지 않았다. 실제 휴대폰에서도 재지 않았다. **판매하거나 지급하기 전에 여러 명이 입은 상태의 속도를 먼저 잰다.** 무거우면 `CostumeController`의 `closeBy`, `crowd`를 줄인다.
