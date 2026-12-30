# HALF DRAW 작업 지침

이 저장소 전체에 적용한다. 이전 대화가 없어도 아래 순서로 시작한다.

## 시작

1. [인수인계](docs/HANDOFF.md), [최근 변경](CHANGELOG.md), [개발 명령](README.md#개발)을 읽는다. 현재 열린 PR과 담당자가 겹치는지 확인한다.
2. `git status -sb`, `git remote -v`, `git fetch origin`, `git log -5 --oneline origin/main`으로 작업 위치와 기준을 확인한다. 미커밋 작업을 덮어쓰지 않는다. 다른 작업이 진행 중이면 별도 worktree를 쓴다.
3. 새 작업은 `git switch --no-track -c <유형>/<짧은-이름> origin/main`으로 시작한다. 예를 들어 `fix/round-movement`를 쓴다. 기존 PR을 이어받을 때는 해당 PR의 최신 head와 검토 의견부터 확인한다.

## 작업과 검증

- Git의 `src/`를 원본으로 유지한다. Studio에서 별도로 수정한 내용이 있으면 먼저 비교한다. [Rojo 매핑](default.project.json)과 [설계 명세](docs/MASTER_SPEC.md)를 확인한다.
- 클라이언트는 화면과 입력, 서버는 매칭·판정·보상·저장, 공유 모듈은 규칙과 계약을 담당한다. 패킷을 바꾸면 송신·수신 양쪽과 테스트를 함께 확인한다.
- [README의 검사 명령](README.md#개발)과 `git diff --check`를 실행한다. 변경한 동작에 맞는 회귀 테스트를 추가한다. 화면·조작 변경은 Studio에서 재현하고 기기, 방향, 실제로 확인한 경로를 적는다. 시뮬레이터와 실기기, 모의 투표와 실제 다인 플레이를 구분한다.
- 사용자 데이터, 토큰, 쿠키, 개인 경로는 문서나 커밋에 넣지 않는다. 라이브 게시, 판매 설정, 운영 저장소 변경은 별도 요청이 있어야 한다.

## 전달

1. 코드와 문서를 같은 PR에 담는다. 문서 전용 작업도 [CHANGELOG.md](CHANGELOG.md)에 한국 시간, 변경·영향, 검증, 남은 작업을 남긴다. [인수인계](docs/HANDOFF.md)는 현재 상태와 다음 확인 절차로 갱신한다. 기존 이력은 보존한다.
2. 필요한 파일만 스테이징하고 `git diff --cached --check`와 `git diff --cached`를 검토한다. 작업 브랜치만 push한다. **main에 직접 push하거나 강제 push하지 않는다.**
3. [PR 양식](.github/pull_request_template.md)에 따라 `main` 대상 PR을 연다. PR 번호가 생기면 로그에 링크를 채워 같은 브랜치에 추가 커밋한다. 미래 머지 시각이나 미실행 검사 결과를 미리 쓰지 않는다.
4. 최종 diff와 대상 브랜치, 최신 head SHA, 충돌, 리뷰 및 검사 상태를 확인하고 [저장소 검토 원칙](README.md#검토와-머지)에 따라 squash merge한다. 필요한 승인이나 검사가 막혔다면 열린 PR과 정확한 보류 사유를 인계한다.
5. 머지 후 `git fetch origin main`으로 머지 SHA가 `origin/main`에 포함되는지 확인한다. 로컬 작업을 보존하면서 `main`을 fast-forward한다. 결과에 PR URL, 머지 SHA, 실제 머지 시각(KST), 검증 결과와 미확인 범위를 남긴다. GitHub 머지와 Roblox 게시 여부는 각각 보고한다.

## 변경 기록 양식

시각은 한국 시간으로 변환해 기록한다. PowerShell에서는 `[TimeZoneInfo]::ConvertTimeBySystemTimeZoneId([DateTimeOffset]::UtcNow, 'Korea Standard Time').ToString('yyyy-MM-dd HH:mm:ss')`로 확인할 수 있다.

```markdown
## YYYY-MM-DD HH:mm:ss KST · 변경 제목

- **PR** [#번호](PR 주소)
- **변경** 사용자에게 달라지는 점과 주요 파일
- **검증** 실행한 검사, 환경과 결과
- **남음** 미검증 항목, 재현 순서와 게시 여부
```
