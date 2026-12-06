# Project Instructions

## Project Identity

`26_LM / LivingMansion`은 Godot 기반 뱀서라이크 + 이동하는 성 디펜스다. 성을 이동하고 내부 슬롯에 영웅/시설을 배치해 자동 전투·웨이브·보스·영구 강화를 반복한다.

2026-11-07 사용자 직접 정정 및 복구 요청: 원본 `docs/superpowers/specs/2026-05-14-LM-design.md`를 장르/핵심 루프 기준으로 한다. 이전 탐색형 정체성은 후대 요약의 오인이며 탐색 씬은 역사로 보존한다.

## Authoritative Stack

- Godot `project.godot`, `scenes/`, `scripts/`, `resources/`, `autoloads/`, `assets/`를 기준으로 한다.
- `addons/gut`와 `tests/`는 Godot 테스트 기준으로 본다.
- package.json 부재는 결함이 아니라 Godot 프로젝트 특성으로 취급한다.

## Build And Verification

- Godot/GUT 테스트가 가능하면 `tests/` 아래 테스트를 우선 실행한다.
- 씬 변경 시 Godot 에디터 기준으로 로딩, 노드 참조, 리소스 경로를 확인한다.
- 빌드/릴리즈는 Godot export 기준을 확인한 뒤 마지막에 한 번만 수행한다.

## Documentation Rules

- `docs/LivingMansion_기획서.md`와 `docs/LivingMansion_기획서.html`을 함께 유지한다.
- `docs/next_improvement_instruction.md`는 원본 전투 루프 복구/검증의 다음 행동 기준으로 유지한다.
- 성 이동, 배치, 자동 전투, 성장/보상 흐름이 바뀌면 GDD와 HTML을 같이 갱신한다.

## Resource And Preview Rules

- 대표 이미지는 `docs/LivingMansion_gameplay_preview.png`와 `_workspace_docs/project_previews/26_LivingMansion_LivingMansion_gameplay_preview.png` 계열을 우선한다.
- 리소스 변경 시 `.import` 파일과 Godot 리소스 참조를 함께 확인한다.
- 전투 UI는 HP/경험치/웨이브와 배치·강화·정비의 결과가 즉시 보이게 한다.

## AI-Assisted Workflow

1. Plan: 플레이어가 확인할 이동·배치·전투·다음 성장 선택을 먼저 정한다.
2. Split: 씬/스크립트/리소스/문서 작업을 분리한다.
3. Build: Godot 구조를 유지하며 좁게 수정한다.
4. Verify: GUT 테스트, 씬 로딩, GDD/HTML 동기화, 대표 이미지 참조를 확인한다.
5. Reflect: Godot 전용 예외는 이 파일에 남긴다.

## Do Not

- Godot 리소스 참조를 확인 없이 파일만 이동하지 않는다.
- npm/Vite 프로젝트처럼 재구성하지 않는다.
- 전투/성장 규칙을 문서와 구현 중 한쪽에만 바꾸지 않는다.


## 실행파일 단일 배치 — 2026-11-03 사용자 요청
- Windows 배포는 프로젝트 폴더에서 `node scripts/package-single.cjs`로 수행한다. Godot 프로젝트 구조와 기존 Windows export preset을 유지하며 npm 프로젝트로 바꾸지 않는다.
- 최종본: D:/CodexOutputs/LivingMansion/LivingMansion.exe. 버전·해시는 current-release.json에 기록한다.
- 기존 Windows Desktop preset의 embedded PCK=true를 확인한 뒤 작업 폴더에 export한다. 성공·해시 확인 후 최종본 교체와 임시 portable 제거를 수행하고, 실패 시 기존 최종본을 보존한다.
- Godot 엔진이 PATH에 없으면 GODOT_BIN 환경변수로 설치된 엔진의 절대 경로를 지정한다. 엔진/템플릿을 자동 설치하지 않는다.
- 에디터의 직접 export는 이 배치기를 거치지 않으므로 검토·배포에는 위 명령을 사용한다. 루트/release/날짜별/Drive에 추가 EXE를 자동 복사하지 않는다.
- 이 변경은 사용자가 Codex에 직접 요청한 빌드 배치 범위다. 게임 규칙, 리소스 참조, 저장 데이터는 변경하지 않는다.


## 게임 레퍼런스 공통 규칙 — 2026-11-06 사용자 확정

- 플레이·아트·UI 개선 레퍼런스는 항상 실제 게임으로 선정한다. 해도·박물관·회화 등 비게임 자료로 대체하지 않는다.
- 참고 게임명, 직접 확인한 화면/플레이 구간과 출처, 플레이·아트·UI별 채택/제외 요소를 기존 기획·디자인 기록에 남긴다. 가능하면 관련 게임 둘 이상을 비교하며, 미확인 자료를 실제 검토했다고 주장하지 않는다.
- 기존 게임의 핵심 경험과 아트 정체성을 보존하고 상업용 자산은 무단 복사하지 않는다. 이전 비게임 참고 기록은 보존하되 다음 해당 화면 개선에서 게임 기준으로 재검토한다. 이번 규칙 반영은 기존 아트 재검증 완료가 아니다.
- 상세 기준: `C:/Users/bada/AI-WORK-RULES.md`의 `Game references must be actual games`. 이 사용자 최신 결정은 이전 참고 방향보다 우선한다. 기존 코드·저장·동시 작업은 유지한다.
