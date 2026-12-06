# LivingMansion 다음 개선 기준

2026-11-07 원본 전투 복구 요청이 아래 탐색형 지시보다 우선한다. 원본 May14 설계와 복구 계획을 기준으로 스테이지1 성 이동·배치·자동 전투·웨이브/보스·성장/정산을 검증한다. 최종 EXE 확인 뒤 실제 플레이어의 이동/편성/강화 이해도와 반복 플레이 재미를 평가한다. 후속 스테이지, 정비 중 아이템, 전투 중 상점은 현재 구현 완료로 표시하지 않는다.

---
아래는 이전 버전의 기록이다.

﻿# LivingMansion Next Improvement Instruction

Date: 2026-07-02

## Goal
Close the remaining persona confidence gap by proving that the first-room loop is understandable to real players, not only technically functional.

## Current State
- Godot/GUT validation is live again: 2026-07-02 headless run passed 2 scripts / 10 tests / 21 asserts.
- Current GDD/update/persona docs were rewritten into readable UTF-8 Korean.
- Runtime feature work is not the next step until the first-room prototype test is observed.

## Next Batch Instructions
1. Run the 10-person first-room prototype test from `docs/first_room_prototype_test_rubric.md`.
2. Record whether each tester can explain the clue change, next-room reason, and replay interest.
3. If fewer than 7/10 testers understand the clue change, improve clue feedback copy before adding new rooms.
4. If fewer than 6/10 testers choose the next room for a clue/risk/reward reason, improve next-room cards before adding combat depth.

## Completion Rules
- Do not add new room content until the first-room loop passes the rubric.
- If runtime source changes, rerun Godot/GUT tests.
- If docs change, keep `LivingMansion_기획서.md/html`, update history, and persona feedback in sync.

## 2026-09-18 전체 프로젝트 공통 완료 조건

1. **첫 5분 핵심 루프**: 시작 10초 안에 목표가 읽히고, 5분 안에 첫 판단→실행→결과→보상/손실→다음 목표가 한 번 완결되어야 한다.
2. **판단 전후 피드백**: 선택 전 예상 이득·위험·비용, 실행 직후 성공·실패·상태 변화, 결과 화면의 원인·변화·다음 점검 행동을 같은 흐름으로 제공한다. 정답을 자동 추천하지 않는다.
3. **출시 증거 패키지**: 테스트·빌드·첫 5분 수동 확인·대표 실행 화면·로딩/빈 상태/오류/저장 복귀·버전과 검증 날짜를 기록한다. 수행하지 않은 항목은 미검증으로 표시한다.

공통 기준 원문: `C:\Development\_workspace_docs\전체_프로젝트_공통_개선기준_2026-09-18.md`

## 2026-09-18 프로젝트별 고유 개선 3개
> 아래 세 항목은 이 프로젝트의 고유 우선순위다. 구현 후에만 완료로 표시한다.

1. 단서 획득 직후 관계·사건·다음 방 선택 변화를 표시
2. 저택 지도에 미확인 위험과 조사 완료 근거를 구분
3. 한 방에서 단서·추론·인물 반응이 끝나는 대표 장면 완성

## 2026-11-07 사용자 승인 구현 이후 다음 검증

사용자가 지하실 종료·응접실 재방문 분기를 구현하도록 직접 승인해 v0.2.3 범위로 진행했다. 이제 기존 첫 방 관찰에 이어 직행과 증언 경로의 이유·차이 및3방 종료 인식을 실제10인으로 관찰한다. 자동QA/개발자 조작은 참가자 결과로 집계하지 않는다. 추가 방/대형 퍼즐/실시간NPC를 다음 우선순위로 자동 확장하지 않는다.


### P2 실제 최종 검증

2026-12-05 P2 선택 범위 로컬 최종0.3.8 검증 완료. 웨이브의 실제 최대 단일 HP 감소·피격 방향과 최근 기록된 슬롯/유닛의 공격 시작을 정비·승패 결과에 연결했다. 강화 카드는 현재 편성의 기존 수식에 따른 위력/회복 요청/발동 골드/마나 기여분 전후를 표시한다. 최대 레벨과 중복 인스턴스의 실제 수락 대상 경계,960 화면의 카드 높이도 수정했다. Godot4.6 실제 엔진 fixture44항목:0초과 HP 손실과 치명타 전 기록, 동률,3·7슬롯 교환·15초 유지,9역할의 실제 upgrade 전후, 수치 비변경,3카드·결과 배치를 확인했다. 381개 내장파일 전체·647개 최초 실제 원본과 기존 가져오기 설정 보존, 기존 공식4.6 release 템플릿의104577024섹션 바이트 일치를 대조했다. 실제 후보/최종본의 메뉴·3슬롯 배치·이동·자율 공격·HP96·실제 성장과 첫 정비 회고를 확인했다. 후보는 남쪽4HP/슬롯2 마법사13회, 최종은 서쪽4HP/슬롯3 Lv2 연발 쇠뇌22회를 표시했다. 두 실행에서 정상 제공된 쇠뇌 강화8.0→9.6을 읽고 실제 선택했다. SHA256 42b1c99799594eaabf4a2588337709e3e1e69f57f1f57c571e1c23ea178d8745. 기존15초 템포·전투·성장·영구 저장·보상·RNG는 유지했다. 무제한 정비, 지원 기여 귀속, 전체 보스/7슬롯 실제 캠페인·GPU 픽셀·사람 학습·청감은 이번 인증 범위가 아니다. ObjectDB/리소스 종료 경고는 남아 있다. 최초 모델 제안의 로컬 검증 실패와 캡션/카드 범위 실패를 보존했다. 증거 D:\CodexBuilds\tasks\persona-p2p3-20261204\26\root-closeout-check.json.


### 2026-12-05 정비 교환 표시

- **정비 중 슬롯 교환 표시**: 정비 화면에서 슬롯 교환이 실제로 성공해 유닛 배치가 바뀐 두 슬롯에만, 기존 원형 발판 위에 약 0.65초의 절제된 따뜻한 색 고리가 나타난다. 정비 중 일시정지 상태에서도 시간이 유지되며 전투 재개 후 곧 사라진다. 같은 슬롯·잘못된 번호·빈 슬롯끼리의 교환, 최초 배치/배치 연출에서는 표시하지 않는다. 효과 축소(F9) 모드에서는 표시하지 않으며 기존 설정은 바뀌지 않는다. 피해량·처치 귀속은 표시하지 않는다.

0.3.9 소스·후보·표준 실행본 검증 완료. 실제 피격 방향·공격 시작과 기존15초 규칙은 유지하며 청감·사람 선호 검증은 별도다.


### 2026-12-05 교환 표시 최종 검증

2026-12-05 v0.3.9 최종 로컬 검증: 정비에서 실제 이동한 두 슬롯만 기존 발판에 따뜻한 고리로 표시한다. 약0.65초로 제한하며 정비 중에는 세계와 함께 유지되고 실제 준비 버튼으로 전투를 재개하면 줄어 사라진다. 같은 슬롯·잘못된 번호·빈 슬롯끼리 교환과 최초 배치에는 표시하지 않고 효과 축소(F9)를 따른다. 기존 피격 방향·공격 시작·15초 정비·위력·이동·성장·보상·RNG·저장은 유지했다. 실제 엔진3·7슬롯 회귀26항목, 기존 전투/강화44항목, GUT31테스트106검증 통과. 후보와 표준 EXE에서 정상 메뉴/배치·이동·자동전투·실제 성장/정비 후 1·3번 슬롯 교환과 준비/표시 만료를 확인했다. 최종 회고는 최대 단일 HP 감소 4.0 · 북이며, 교환 표시는 정비 중0.65초 유지→준비 후 약0.547초→0을 관측했다. 전체381내장파일·651빌드입력 및 공식 release 템플릿104577024섹션 바이트 대조 완료. D:/CodexOutputs/LivingMansion/LivingMansion.exe SHA256 7bbeb4a88303997ca14afa2c73982b53a063d870705fca8c10838260cb1f044b. 이번 후보·임시 구최종 중복본은 정확한 해시 확인 후 정리한다. 비가시·무음 headless 상태 검증으로 GPU 화면/미적 선호·청감·사람 학습/재미·전체 캠페인 인증은 아니다. 기존 ObjectDB/종료 시 리소스 경고는 남아 있다. 일반 명중/사망/성 피격의 형태 재작업은 실제 혼동 관측이 조건이었으므로 기존 tint/그림을 유지했다.


## 2026-12-06 최신 UI 실행본 반영 대기 — 0.3.10

- 이미 커밋된 배치 안내 문구·중복 툴팁 정리를 기존 Godot 빌드에 반영한다. 버전 메타데이터 외의 게임 규칙을 추가 변경하지 않는다.
- 기존 최종 0.3.9를 후보 검증 전까지 유지한다. 현재 단계는 버전·빌드 준비이며 0.3.10의 후보·표준 실행 검증은 아직 대기다. 근거: D:/CodexBuilds/tasks/presentation-implementation-20261205/git-drive-20261206/latest-26.


## 2026-12-06 최신 UI 실행본 0.3.10 검증

배치 안내 문구를 유지하고 중복 툴팁·안내 숨김을 정리한 최신 소스를 실행본에 반영했다. 정비 교환 표시·기존 전투/성장 규칙을 유지한다. 연출 fixture26 및 GUT 전체 통과. 후보·표준 실행본에서 실제 메뉴/배치/이동 입력 → 자율 전투·성장·첫 정비·실제 두 슬롯 교환/준비/수명 소멸을 확인했다. 전체 내장 PCK 381개 항목, 정본/전용 빌드 입력과 공식 엔진 템플릿을 대조했다. 최종 0.3.10: D:/CodexOutputs/LivingMansion/LivingMansion.exe (SHA-256 5219859f3604b6f292a31194990ea33005e0dce15fee3dd805d4ab3b260b6906). 숨김·음소거·headless 검증이며 사람의 GPU 화면/청감·미감·학습/재미·전체 캠페인 인증은 아니다. 근거: D:/CodexBuilds/tasks/presentation-implementation-20261205/git-drive-20261206/latest-26/root-closeout-check.json.
