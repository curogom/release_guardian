# Codex 작업 지시 프롬프트 모음

이 문서는 [PRODUCTION_ROADMAP.md](PRODUCTION_ROADMAP.md)의 각 스프린트·태스크를 **로컬 Codex에 그대로 복사해 지시할 수 있도록 작성한 프롬프트 템플릿**입니다.

---

## 사용 방법

1. 먼저 **Sprint 1**부터 순서대로 하나씩 Codex에 전달합니다.
2. 각 스프린트가 끝나면 하단의 **[스프린트 완료 후 검수 요청 프롬프트]**로 결과를 교차 검증하거나, `docs/PRODUCTION_ROADMAP.md`의 체크박스를 업데이트합니다.
3. 특정 태스크만 따로 실행하고 싶다면 **[단일 태스크 실행 프롬프트]**를 사용합니다.

---

## Sprint 1 프롬프트 — 저장소 정비, 모듈 분리, 엔진 이벤트 & P0 UI 버그 수정

```text
작업 폴더 `/Users/curogom/dev/release_guardian`에서 `docs/PRODUCTION_ROADMAP.md`의 Sprint 1(`T0-1`, `T0-2`, `T0-3`, `T1-1`, `T1-2`)을 순서대로 진행해줘.

먼저 `docs/PRODUCTION_ROADMAP.md`, `docs/CODEX_HANDOFF.md`, `lib/game.dart`, `lib/main.dart`, `test/` 전체를 읽고 현재 상태를 파악한 뒤 작업해.

[필수 준수 사항]
- Flutter SDK는 반드시 FVM(`fvm flutter ...`, Flutter 3.50.1)만 사용하고 임의로 SDK 버전이나 외부 유료 리소스를 추가하지 말 것.
- 기존 게임 규칙(3레인, 3종 도구, 크레딧, 상성 피해, 3웨이브, 시작/일시정지/재시작, 승패)과 기존 테스트 11개는 깨지지 않도록 유지할 것.
- 작업 전 `T0-1` Git 정리 계획(커밋 분리 방식)을 짧게 설명하고, 기존 초기 스테이징과 현재 작업 트리를 안전하게 보존하는 방향으로 처리할 것. (force push나 파괴적 git 명령 금지)

[태스크별 요구사항]
1. T0-1: 현재 작업 트리 상태를 정리해 클린한 베이스라인을 만든다.
2. T0-2: 1,077줄의 `lib/main.dart`를 `lib/engine/`, `lib/state/`, `lib/ui/theme/`, `lib/ui/widgets/`로 역할별 분리한다.
3. T0-3: `lib/game.dart`의 `step()`이 사격 대상, 피해량, 상성 여부, 처치, 누출, 웨이브 전환을 담은 `StepResult`를 반환하도록 확장하고, UI가 `step()` 이전 스냅샷 추측 대신 `StepResult`를 기반으로 사격선과 피드백을 그리도록 변경한다.
4. T1-1:
   - 방어 장비 육각 프레임과 장비명(`테스트`/`리뷰`/`샌드박스`/`배치`)이 겹치지 않도록 레이아웃을 수정한다.
   - 사격선 끝점 Y좌표를 타깃 위협의 실제 표시 행과 일치시키고, 위협 처치 직후 빈 레인(`CLEAR`)이나 일시정지/종료 시 허공 사격선이 남지 않게 한다.
5. T1-2:
   - 360×800 모바일 화면에서 하단 상태 메시지 박스가 `bottomNavigationBar`에 가려지지 않도록 수정한다.
   - `_CircuitPainter.shouldRepaint`가 실제 변경된 필드만 비교하도록 최적화한다.

[완료 및 검증 조건]
- T1-1, T1-2 결함에 대한 회귀 위젯 테스트를 추가한다.
- 아래 명령을 모두 실행해 통과 결과를 그대로 보고한다:
  1) `fvm flutter analyze`
  2) `fvm flutter test`
  3) `fvm flutter test test/visual_capture_test.dart --dart-define=CAPTURE=true --dart-define=ROUND=sprint1`
  4) `fvm flutter build web --release --no-web-resources-cdn`
- 새로 캡처된 `sprint1-*` 데스크톱/모바일 이미지를 직접 확인해 텍스트 겹침, 허공 사격, 모바일 하단 잘림이 해결됐는지 검증하고 `docs/PRODUCTION_ROADMAP.md`의 완료 항목을 체크한다.
```

---

## Sprint 2 프롬프트 — 게임성·전략 깊이 확장, 다중 스테이지, 4단계 튜토리얼

```text
작업 폴더 `/Users/curogom/dev/release_guardian`에서 `docs/PRODUCTION_ROADMAP.md`의 Sprint 2(`T2-1`, `T2-2`, `T2-3`)을 구현해줘.

먼저 `docs/PRODUCTION_ROADMAP.md`, `docs/SCENARIO.md`, `lib/engine/`, `lib/ui/`를 읽고 Sprint 1 이후의 현재 아키텍처를 기준으로 설계한 뒤 구현해.

[필수 준수 사항]
- 시뮬레이션 로직은 UI와 완전히 분리된 결정론적 구조(`lib/engine/`)를 유지할 것.
- 모든 신규 규칙과 스테이지는 단위 테스트로 클리어 가능성과 패배 조건을 자동 검증할 것.
- FVM(`fvm flutter`) 환경 유지.

[태스크별 요구사항]
1. T2-1 (전략적 깊이):
   - 후반 웨이브에서 레인별 혼합 유형 위협이 등장하도록 패턴을 확장해, 초반 고정 배치만으로 끝나지 않게 한다.
   - 크레딧 소비처를 추가한다: 방어 장비 업그레이드(Lv.1~3) 및 교체/철거 시 부분 환불, 그리고 쿨다운 또는 크레딧 기반 긴급 스킬 1종(예: `핫픽스/롤백` 등 테마에 맞는 스킬)을 도입한다.
   - 기존 1스테이지의 튜토리얼 성격은 유지하되 전체 플레이 타임이 2~5분 수준의 몰입감을 갖도록 밸런스를 조정한다.
2. T2-2 (스테이지·모드·평가):
   - 데이터 주도 테이블 구조로 최소 4개 시나리오 스테이지(예: 첫 배포, 막판 수정 러시, 트래픽 폭주, 긴급 보안 패치)와 난이도 선택(표준/하드코어) 또는 무한 웨이브(Endless) 모드를 추가한다.
   - 클리어 시 등급(S/A/B/C 또는 별 1~3개), 점수, 방어 통계(차단 수, 남은 무결성, 소비 크레딧)를 계산해 결과 리포트에 표시한다.
3. T2-3 (시나리오 & 4단계 튜토리얼):
   - `docs/SCENARIO.md`에 정의된 4단계 인터랙티브 튜토리얼(경로 안내 → 테스트 배치 → 첫 웨이브 실행 → 상성/도구 역할 소개)을 구현하고, 스킵 및 다시 보기 기능을 제공한다.
   - 각 웨이브 시작 시 스토리 문구 배너를 보여주고, 패배 시 어떤 레인에서 어떤 오류에 뚫렸는지 원인 피드백을 안내한다.

[완료 및 검증 조건]
- 모든 스테이지의 자동 시뮬레이션 클리어/패배 단위 테스트와 튜토리얼 완주/스킵 위젯 테스트를 작성한다.
- `fvm flutter analyze`, `fvm flutter test`, `fvm flutter build web --release --no-web-resources-cdn` 통과를 확인한다.
- 360×800 및 1280×900에서 오버플로우나 조작 가림이 없는지 캡처 검증 후 `docs/PRODUCTION_ROADMAP.md` 체크박스를 업데이트한다.
```

---

## Sprint 3 프롬프트 — 60fps VFX/연출, 사운드/햅틱, 커스텀 아트 & 한글 폰트

```text
작업 폴더 `/Users/curogom/dev/release_guardian`에서 `docs/PRODUCTION_ROADMAP.md`의 Sprint 3(`T3-1`, `T3-2`, `T3-3`)을 구현해줘.

먼저 `docs/PRODUCTION_ROADMAP.md`, `docs/VISUAL_REVIEW.md`, `pubspec.yaml`, `lib/` 구조를 확인하고 작업해.

[필수 준수 사항]
- 외부 유료 에셋이나 계정/API 키를 추가하지 말 것. 추가하는 오픈소스 폰트·오디오·패키지는 상업적 이용이 가능한 라이선스(MIT/BSD/Apache-2.0/SIL OFL/CC0 등)만 사용하고 출처/라이선스를 문서에 명시할 것.
- `모션 줄이기`(앱 옵션 + OS `disableAnimations`)가 켜졌을 때 화면 진동, 과도한 플래시, 이동 보간, 파티클이 안전하게 비활성화/축소되도록 보장할 것.
- 테스트 환경(`flutter test`)에서 오디오 플러그인이나 폰트 로드가 실패하지 않도록 추상화/모킹할 것.

[태스크별 요구사항]
1. T3-1 (60fps 게임 필 & VFX):
   - 결정론적 시뮬레이션 틱은 유지하면서, `Ticker` 기반 연속 이동 보간 및 이펙트 레이어를 구현한다.
   - 전투 연출 추가: 배치 펄스, 상성 약점 타격(`-3 약점!`) vs 저항(`-1`) 플로팅 데미지 팝업, 광선 페이드 아웃, 위협 피격 플래시·파괴 파티클, 코어 누출 시 화면 진동 및 붉은 비네트.
2. T3-2 (오디오 & 햅틱):
   - 웹(Autoplay 정책 대응: 첫 사용자 제스처 시 활성화)과 macOS에서 안정적으로 동작하는 오디오 매니저를 구현한다.
   - SFX(선택, 배치, 업그레이드/교체, 발사, 약점 타격, 처치, 누출 경보, 웨이브 클리어, 승리/패배)와 루프 BGM, 음소거 및 볼륨 제어를 추가한다.
   - 모바일 환경에서 배치/누출 등 주요 이벤트에 `HapticFeedback`을 연결한다.
3. T3-3 (커스텀 아트 & 폰트 번들링):
   - 네온 사이버 회로 테마에 맞는 커스텀 벡터/SVG 또는 `CustomPainter` 기반의 고유한 위협·방어 장비·릴리스 코어 그래픽으로 고도화한다.
   - `Pretendard` 또는 `Noto Sans KR` 서브셋 폰트를 `assets/fonts/`에 번들링하고 `pubspec.yaml`과 테마에 등록해 macOS/Windows/Linux/모바일 브라우저에서 일관된 한글 렌더링을 보장한다.

[완료 및 검증 조건]
- `fvm flutter analyze`, `fvm flutter test`, `fvm flutter build web --release --no-web-resources-cdn` 전체 통과.
- 번들 폰트·오디오 포함 후 웹 빌드 크기 변화를 보고하고, `sprint3-*` 캡처 이미지로 데스크톱/모바일 시각 품질을 검증한 뒤 `docs/PRODUCTION_ROADMAP.md`를 업데이트한다.
```

---

## Sprint 4 프롬프트 — 메타 UX, 로컬 저장, 단축키/접근성, 브랜딩 & 배포 자동화

```text
작업 폴더 `/Users/curogom/dev/release_guardian`에서 `docs/PRODUCTION_ROADMAP.md`의 Sprint 4(`T4-1`, `T4-2`, `T4-3`, `T5-1`, `T5-2`, `T5-3`, `T6-1`)을 진행해줘.

먼저 `docs/PRODUCTION_ROADMAP.md`, `web/index.html`, `web/manifest.json`, `macos/Runner/Configs/AppInfo.xcconfig`, `pubspec.yaml`을 확인하고 작업해.
(번들 ID나 배포 도메인이 미정이라면 플레이스홀더로 표시하고 변경 위치를 명확히 안내할 것.)

[태스크별 요구사항]
1. T4-1 (화면 플로우):
   - 타이틀 화면 → 스테이지 선택/최고기록 → 전투 → 결과 리포트 → 다음 스테이지/재도전/메인 흐름을 완성한다.
   - 상성·오류 도감(Help/Codex)과 설정 모달(BGM/SFX 볼륨, 음소거, 모션 줄이기, 게임 배속 `1x/2x`, 튜토리얼 초기화, 오픈소스 라이선스)을 추가한다.
2. T4-2 (로컬 저장소):
   - 스테이지 해금, 최고 점수/등급, 사운드/모션/배속 설정, 튜토리얼 완료 여부를 로컬에 영속 저장하고 복원한다(테스트용 인메모리 구현 포함).
3. T4-3 (키보드 단축키 & 접근성):
   - 데스크톱/웹 키보드 단축키 추가: `1/2/3`(장비 선택), `Q/W/E` 또는 `A/S/D`(레인 배치), `Space`(시작/일시정지), `R`(재시작), `M`(음소거), `F`(배속 전환).
   - `Semantics` 라벨 정리, 색맹 대응 시각 구분 강화, 시스템 텍스트 스케일 1.5x~2.0x 회귀 테스트 추가.
4. T5-1 (브랜딩 & 플랫폼 메타데이터):
   - 게임 컨셉에 맞는 전용 앱 아이콘·파비콘·PWA 마스크 아이콘 생성 및 적용.
   - `web/index.html`에 커스텀 초기 로딩 화면, `viewport-fit=cover`, Open Graph 메타태그 추가.
   - `macos/Runner/Configs/AppInfo.xcconfig`의 `com.example.*` 기본값 제거 및 정식 메타데이터 정비.
5. T5-2 (CI/CD):
   - `.github/workflows/ci.yml` 작성 (FVM Flutter 3.50.1 기반 `analyze`, `test`, `build web --release`).
   - 웹 배포 워크플로 템플릿 및 macOS 릴리스 사이닝/공증 체크리스트 문서(`docs/RELEASE_CHECKLIST.md`) 작성.
6. T5-3 (운영·법적 요소):
   - 앱 버전 표기, `showLicensePage` 연결, 로컬 실행/개인정보 미수집 고지, 전역 에러 바운더리(`FlutterError.onError`, `PlatformDispatcher.instance.onError`) 추가.
7. T6-1 (QA 준비):
   - 크로스브라우저(Chrome/Safari/Firefox, iOS Safari, Android Chrome) 및 macOS 수동 QA 체크리스트를 `docs/RELEASE_CHECKLIST.md`에 정리하고, 로컬 웹 서버 실행 및 프로파일링 검증 방법을 기록한다.

[완료 및 검증 조건]
- `fvm flutter analyze`, `fvm flutter test`, `fvm flutter build web --release --no-web-resources-cdn` 전체 통과.
- 키보드 조작·영속 저장·텍스트 스케일 테스트 추가 및 통과 확인.
- `docs/PRODUCTION_ROADMAP.md` 체크박스 및 최종 릴리스 준비 상태 요약을 업데이트한다.
```

---

## 단일 태스크 실행 프롬프트 (부분 작업용)

특정 태스크 1~2개만 잘라서 시키고 싶을 때 사용합니다. `<TASK_ID>` 부분만 바꿔서 전달하세요.

```text
작업 폴더 `/Users/curogom/dev/release_guardian`에서 `docs/PRODUCTION_ROADMAP.md`의 `<TASK_ID>` 항목만 구현해줘.

규칙:
- FVM(`fvm flutter`) 사용, 범위 밖 코드의 불필요한 수정 금지.
- 완료 조건에 맞는 단위/위젯 테스트를 추가할 것.
- 작업 완료 후 `fvm flutter analyze`, `fvm flutter test`, `fvm flutter build web --release --no-web-resources-cdn` 결과를 보고하고, UI 변경이 있다면 캡처로 직접 확인한 근거를 남겨줘.
- 완료된 항목은 `docs/PRODUCTION_ROADMAP.md`에 체크 표시해줘.
```

---

## 스프린트 완료 후 검수 요청 프롬프트 (리뷰/감사 용도)

Codex가 스프린트를 마쳤다고 보고했을 때, 객관적으로 품질을 재검증할 때 사용합니다.

```text
`/Users/curogom/dev/release_guardian`의 최근 변경 사항을 `docs/PRODUCTION_ROADMAP.md`의 Sprint <N> 완료 조건 기준으로 엄격하게 검수해줘.

다음을 직접 확인하고 근거와 함께 보고해:
1. `git status` 및 `git diff --stat`으로 의도하지 않은 변경이나 누락 파일 확인
2. `fvm flutter analyze`, `fvm flutter test`, `fvm flutter build web --release --no-web-resources-cdn` 직접 실행 결과
3. 최신 캡처 이미지(데스크톱 1280×900, 모바일 360×800) 육안 검토: 텍스트 겹침, 잘림, 오버플로우, 모션 감소, 승패 화면 결함 여부
4. 남은 결함이나 리스크를 P0(즉시 수정) / P1(다음 스프린트) / P2(개선)으로 분류해 보고
```

---

## 상용 게임급 UI 전면 개편 프롬프트 (UI-Sprint 1 ~ 3)

> 아래 3개 프롬프트는 **“Material 프로토타입 느낌”을 완전히 벗고 상용 게임 UI로 업그레이드**하기 위한 전용 프롬프트입니다. 반드시 [UI_OVERHAUL_SPEC.md](UI_OVERHAUL_SPEC.md)와 함께 **UI-Sprint 1 → UI-Sprint 2 → UI-Sprint 3** 순서로 실행하세요.

### UI-Sprint 1 프롬프트 — 전용 게임 디자인 시스템, 풀스크린 전장 HUD & 인라인 포탑 조작

```text
작업 폴더 `/Users/curogom/dev/release_guardian`에서 `docs/UI_OVERHAUL_SPEC.md`의 **UI-Sprint 1**을 구현해줘.

먼저 `docs/UI_OVERHAUL_SPEC.md`, `docs/PRODUCTION_ROADMAP.md`, `lib/ui/theme/guardian_theme.dart`, `lib/ui/game_screen.dart`, `lib/ui/widgets/game_board.dart`, `lib/ui/widgets/game_controls.dart`, `lib/ui/widgets/mission_controls.dart`, `lib/ui/widgets/arena_field.dart`, `lib/ui/widgets/arena_lane.dart`, `test/` 전체를 읽고 작업해.

[핵심 목표]
지금 전투 화면의 "Flutter Material 대시보드 + 팝업" 인상을 완전히 제거하고, 풀스크린 택티컬 사이버 디펜스 HUD와 전장 직접 조작(인라인 팝오버)으로 교체한다.

[절대 금지 규칙 (위반 시 미완료)]
- 전투 화면의 주 UI(HUD, 커맨드 독, 인라인 포탑 메뉴, 배속/핫픽스/시작 버튼)에 기본 스타일의 `FilledButton`, `OutlinedButton`, `ChoiceChip`, `SegmentedButton`, `SwitchListTile`, `AlertDialog`, `LinearProgressIndicator`를 쓰지 말 것.
- 전투 화면을 `SingleChildScrollView`로 감싸지 말 것. 데스크톱(`1280×900`), 모바일 세로(`360×800`), 모바일 가로(`844×390`) 세 해상도 모두 스크롤 없이 한 화면에 HUD + 3레인 전장 + 커맨드 독이 완결되어야 한다.
- 기존의 3단 중복 헤더(`RELEASE GUARDIAN` + `릴리스 가디언` + `SECTOR 07 / 릴리스 본부를 지켜라`)를 제거할 것.
- 기존의 `전술 관리` `AlertDialog`를 폐기할 것.

[구현 요구사항]
1. 전용 게임 UI 키트(`lib/ui/widgets/tactical_kit.dart`) 작성:
   - `TacticalPanel` (컷-코너 Chamfered 프레임, 내부 그라데이션, 상단 1px 스페큘러 하이라이트, 코너 브래킷, 네온 선택 보더)
   - `TacticalButton` (`primary` / `tactical` / `danger` / `ghost`, 눌림 translateY 깊이감, 최소 44×44 터치 영역)
   - `TacticalSegmentBar` (코어 무결성·웨이브 진행률용 발광 세그먼트 바)
   - `TacticalOverlayModal` (`AlertDialog` 대체용 커스텀 모달 프레임)
   - `AmbientTacticalBackdrop` (미세 그리드 + 비네트 + 은은한 데이터 펄스, `모션 줄이기` 시 정적)
   - 모든 실시간 숫자(크레딧, 무결성, 웨이브, 쿨다운)에 `FontFeature.tabularFigures()` 적용.
2. 풀스크린 전투 화면(`GameScreen`) 재구성:
   - **상단 슬림 HUD 1줄(48~52px)**: 뒤로가기, 스테이지명·난이도, 웨이브 세그먼트 진행바, 코어 무결성 세그먼트 바, 크레딧, **`1x/2x` 배속 원탭 토글**, 일시정지, 음소거/설정 아이콘.
   - **중앙 전장(`Expanded`)**: 가용 화면의 65~80%를 차지하도록 레인 높이를 뷰포트에 맞춰 동적 계산. 모바일 가로에서는 좌측 전장 + 우측 슬림 커맨드 레일 배치.
   - **하단 커맨드 독**:
     - `TurretPainter` 미니 프리뷰 + 이름 + 비용 + 상성 대상 아이콘 + 단축키 뱃지(`[1]`/`[2]`/`[3]`)가 들어간 **전술 포탑 카드 3장**.
     - 실시간 쿨다운 게이지가 표시되는 **핫픽스 전용 스킬 버튼**(클릭 후 레인 선택 또는 가장 위험한 레인에 즉시 타깃팅).
     - 대형 컷-코너 `출격/시작/일시정지/계속` 주 액션 버튼 + 재시작 버튼.
     - 상태 메시지는 레이아웃 높이를 흔들지 않는 슬림 1줄 전술 티커/토스트로 통합.
3. 인라인 포탑 조작(팝업 폐기):
   - 빈 슬롯 클릭 → 선택한 포탑 즉시 배치.
   - 설치된 포탑 클릭 → 해당 포탑 바로 옆/위에 **인라인 전술 팝오버** 표시(`강화 Lv.N (-비용)`, 다른 2종 원탭 교체 + 순비용, `철거 (+환불)`, 해당 레인 핫픽스). 빈 공간 탭 또는 `Esc`로 닫기.
4. 호환성 & 테스트:
   - 기존 엔진 규칙(`lib/engine/`) 및 키보드 단축키(`1/2/3`, `Q/W/E`, `A/S/D`, `Space`, `R`, `M`, `F`)를 100% 유지할 것.
   - `전술 관리` 팝업을 테스트하던 기존 위젯 테스트는 새 인라인 포탑 조작 흐름으로 갱신하고, 세 뷰포트(`1280×900`, `360×800`, `844×390`) 무스크롤/비겹침 회귀 테스트를 추가할 것.

[완료 및 검증 조건]
- `fvm flutter analyze` 이슈 0건
- `fvm flutter test` 전체 통과
- `fvm flutter test test/visual_capture_test.dart --dart-define=CAPTURE=true --dart-define=ROUND=ui1` (데스크톱 1280×900, 모바일 세로 360×800, 모바일 가로 844×390, 인라인 포탑 팝오버 열림 상태 캡처 포함) 생성 및 모든 이미지를 직접 육안 검수
- `fvm flutter build web --release --no-web-resources-cdn` 성공
- 완료 결과를 `docs/PRODUCTION_ROADMAP.md`의 `UI-1`에 반영하고 전후 개선점과 남은 한계를 솔직하게 보고해줘.
```

---

### UI-Sprint 2 프롬프트 — 전장 비주얼 고도화 (Lv.1~3 포탑 진화, 고유 투사체, 스테이지 무드, 웨이브 예고)

```text
작업 폴더 `/Users/curogom/dev/release_guardian`에서 `docs/UI_OVERHAUL_SPEC.md`의 **UI-Sprint 2**를 구현해줘.

먼저 `docs/UI_OVERHAUL_SPEC.md`, `lib/ui/widgets/battlefield_art.dart`, `lib/ui/widgets/enemy_actor.dart`, `lib/ui/widgets/arena_lane.dart`, `lib/ui/widgets/arena_field.dart`, `lib/ui/widgets/combat_fx.dart`, `lib/engine/stage_catalog.dart`를 읽고 UI-Sprint 1 결과 위에 이어서 작업해.

[핵심 목표]
전장 안의 모든 시각 요소(포탑, 투사체, 도로, 적, 본부, 웨이브 예고)의 디테일과 대비를 상용 디펜스 게임 수준으로 끌어올린다.

[구현 요구사항]
1. 포탑 레벨별 외형 진화 & 발사 연출 (`TurretPainter`):
   - `level (1~3)`과 `recoil (0~1)` 파라미터 추가.
   - Lv.1(기본 포신) → Lv.2(장갑 숄더 플레이트 + 이중 에미터 + 2핍) → Lv.3(강화 옥타곤 섀시 + 외곽 발광 에너지 링 + 중화기 머즐 + 3핍)으로 외형이 확연히 진화하게 구현.
   - 발사 순간 포신 반동(Recoil)과 머즐 플래시(Muzzle Flash) 추가. 포탑 선택(인라인 팝오버 열림) 시 레인 조준/사거리 하이라이트 표시.
2. 도구별 고유 투사체 (`ProjectilePainter`):
   - `test`: 고속 시안 트윈 펄스 볼트
   - `review`: 사파이어 다이아몬드 스캔 샤드 + 잔상
   - `sandbox`: 바이올렛 격리 에너지 오브 + 외곽 링
3. 스테이지별 전장 무드 & 도로 디테일 (`RoutePainter`, `HeadquartersPainter`):
   - `firstRelease`(시안), `changeRush`(앰버), `trafficSurge`(코랄-오렌지), `securityPatch`(크림슨-바이올렛), `drill`(스틸 블루)별 바닥 틴트·그리드 광원·게이트 조명 분기.
   - 도로 중앙에 본부로 향하는 미세 발광 방향 셰브론(`› › ›`, `모션 줄이기` 시 정적)과 핫픽스 발동 레인의 냉각 슬로우 필드 오버레이 추가.
   - 본부 코어 크리스탈 맥동 애니메이션 및 무결성 2 이하 위기 경고 점멸 추가.
4. 레인 진입구 위협 예고(Incoming Telegraph):
   - 각 레인 왼쪽 진입 게이트 옆에 현재/다음 스폰 예정 위협 유형 아이콘 배지(읽기 전용 엔진 메타데이터 활용, 시뮬레이션 규칙 불변)를 표시해 플레이어가 혼합 웨이브에 선제 대응할 수 있게 한다.
5. 적 유닛 대비 강화 (`EnemyPainter`, `EnemyActor`):
   - 유형별 언더글로우·림 라이트·선명한 HP바 외곽 테두리·가독성 높은 이름표 정리.

[완료 및 검증 조건]
- `fvm flutter analyze`, `fvm flutter test`, `fvm flutter build web --release --no-web-resources-cdn` 전체 통과.
- Lv.1/Lv.2/Lv.3 포탑 비교, 3종 투사체, 스테이지별 무드(최소 2개 스테이지 비교), 핫픽스 슬로우 필드, 위협 예고 배지가 담긴 `ROUND=ui2` 캡처를 생성하고 직접 육안 검수.
- `docs/PRODUCTION_ROADMAP.md`의 `UI-2` 업데이트 및 검수 결과 보고.
```

---

### UI-Sprint 3 프롬프트 — 타이틀 · 작전 파이프라인 노드맵 · 시네마틱 결과 · 전술 도감/설정

```text
작업 폴더 `/Users/curogom/dev/release_guardian`에서 `docs/UI_OVERHAUL_SPEC.md`의 **UI-Sprint 3**을 구현해줘.

먼저 `docs/UI_OVERHAUL_SPEC.md`, `lib/ui/campaign_screens.dart`, `lib/ui/result_screen.dart`, `lib/ui/widgets/campaign_page.dart`, `lib/ui/widgets/player_settings.dart`, `lib/ui/widgets/tactical_kit.dart`를 읽고 UI-Sprint 1~2의 디자인 시스템과 100% 일관되게 리디자인해.

[절대 금지 규칙]
- 타이틀, 스테이지 선택, 결과, 도감, 설정 화면에서 기본 Material `AppBar`, `AlertDialog`, `FilledButton`, `OutlinedButton`, `ChoiceChip`을 제거하고 `tactical_kit.dart` 컴포넌트로 통일할 것.
- SaaS 랜딩페이지/단순 CRUD 카드 목록 같은 정적 배치를 금지할 것.

[구현 요구사항]
1. 타이틀 화면 (`TitleScreen`):
   - 풀스크린 `AmbientTacticalBackdrop` + 살아 움직이는 미니 전장 디오라마(경로·포탑·코어 펄스, `모션 줄이기` 시 정적).
   - 강렬한 타이틀 엠블럼 + 캠페인 진행 배지(예: `작전 완료 N/4 · S등급 M`).
   - 최근 해금 스테이지로 바로 들어가는 원클릭 **`출격하기 / 이어하기`** 대형 `TacticalButton` + 보조 버튼(`작전 맵`, `상성 도감`, `설정`).
2. 스테이지 선택 (`StageScreen` → 작전 파이프라인 노드 맵):
   - 상단 커스텀 전술 헤더 + `표준 / 하드코어` 컷-코너 난이도 토글.
   - 4개 캠페인 스테이지를 연결선으로 이어진 **배포 파이프라인 노드**(잠금/도전 가능/클리어 + S·A·B·C 메달)로 배치하고, `빠른 훈련`은 별도 훈련 모듈로 분리.
   - 선택한 스테이지의 **작전 브리핑 패널**(등장 위협 유형 아이콘, 웨이브 수, 최고 점수/등급, `작전 개시` CTA) 표시.
3. 시네마틱 전투 결과 (`ResultScreen`):
   - 어두운 전술 디브리프 레이아웃에 대형 **S/A/B/C 등급 스탬프**(등장 스케일 애니메이션 + 네온 글로우; 패배 시 `RELEASE HOLD` 경고 엠블럼).
   - 점수 카운트업(모션 줄이기 시 즉시 표시), 최고 기록 경신 시 `NEW RECORD` 배지, 3개 핵심 통계 타일(차단 수 / 남은 무결성 / 소비 크레딧), 패배 시 결정적 침입 경로·오류 강조 카드.
   - `다음 작전`(강조) / `재도전` / `작전 맵` / `메인` 전술 버튼.
4. 전술 도감 & 설정 (`TacticalOverlayModal`):
   - 상성 도감: `TurretPainter` 미니 아이콘 → 화살표 → `EnemyPainter` 미니 아이콘 + 피해 수치 시각 매트릭스 + 키보드 키캡 배지(`[1]` `[2]` `[3]` `[Q/W/E]` `[Space]` `[R]` `[M]` `[F]`).
   - 설정: 커스텀 전술 토글/볼륨 슬라이더 + 앱 버전·라이선스·튜토리얼 초기화.

[완료 및 검증 조건]
- `fvm flutter analyze`, `fvm flutter test`, `fvm flutter build web --release --no-web-resources-cdn` 전체 통과.
- 데스크톱(`1280×900`) 및 모바일(`360×800`)에서 타이틀, 작전 노드맵, 도감 모달, 설정 모달, 승리/패배 결과 화면의 `ROUND=ui3` 캡처를 생성하고 직접 육안 검수.
- Chrome에서 타이틀 → 이어하기/노드맵 → 전투(인라인 강화/핫픽스/2배속) → 결과 → 다음 작전 흐름을 직접 플레이 검증하고 `docs/PRODUCTION_ROADMAP.md`의 `UI-3`을 완료 처리해줘.
```

---

### UI 개편 전용 깐깐한 검수 프롬프트 (UI-Sprint 완료 후 사용)

```text
`/Users/curogom/dev/release_guardian`의 UI 개편 결과를 `docs/UI_OVERHAUL_SPEC.md`의 "금지 규칙" 및 "비주얼 통과 판정 기준"으로 엄격하게 감사해줘.

다음을 코드 검색과 실제 캡처 이미지 육안 검토로 확인하고, 통과/미달을 솔직하게 판정해:
1. `lib/ui/`에서 주 화면에 기본 Material 위젯(`AlertDialog`, `AppBar`, `LinearProgressIndicator`, 스타일 미적용 `FilledButton`/`ChoiceChip`/`SwitchListTile`)이 남아있는지 전수 검색
2. 최신 캡처(`1280×900`, `360×800`, `844×390`)를 직접 열어 다음을 검사:
   - 전투 화면이 스크롤 없이 풀 뷰포트로 들어가며 전장이 주인공 비중(65%+)을 차지하는지
   - `전술 관리` 팝업 없이 인라인 포탑 조작 + 핫픽스 + `1x/2x` 배속이 즉시 보이는지
   - 포탑 Lv.1/2/3 외형 차이와 스테이지별 무드 차이가 확실히 보이는지
   - 타이틀/노드맵/결과 화면이 프로토타입이 아닌 상용 게임처럼 보이는지
3. `fvm flutter analyze`, `fvm flutter test`, `fvm flutter build web --release --no-web-resources-cdn` 실행 결과
4. 남은 프로토타입 요소나 결함을 P0(즉시 수정) / P1(추가 폴리싱)으로 정리해 보고
```

---

## 출시 마감 폴리싱 프롬프트 (P0 비주얼·레이아웃 결함 수정 + 밝은 캠퍼스 사운드 매칭 + Git 정리)

> 2.5D 캠퍼스 전장 전환 및 12종 버그 도감 구현 이후 발견된 **실제 캡처 결함(P0)**과 **오디오 톤 불일치(P1)**, **미커밋/95MB 증거 파일 정리**를 한 번에 마감하는 프롬프트입니다.

```text
작업 폴더 `/Users/curogom/dev/release_guardian`에서 현재 2.5D 캠퍼스 빌드의 **출시 마감 폴리싱(P0 비주얼/레이아웃 결함 + 밝은 캠퍼스 오디오 매칭 + 안전한 Git 정리)**을 진행해줘.

먼저 `git status`, `docs/PRODUCTION_ROADMAP.md`, `lib/ui/widgets/combat_fx.dart`, `lib/ui/widgets/launch_map.dart`, `lib/ui/widgets/launch_scenery.dart`, `lib/ui/widgets/status_message.dart`, `lib/ui/widgets/arena_lane.dart`, `lib/ui/campaign_screens.dart`, `lib/ui/result_screen.dart`, `scripts/generate_game_audio.py`, 그리고 최신 캡처(`docs/visual-evidence/launch-ground-*.png`)를 확인한 뒤 작업해.

[필수 준수 사항]
- FVM(`fvm flutter`, Flutter 3.50.1)만 사용하고, 기존 결정론적 엔진 규칙·65개 테스트·12종 버그 도감·로컬 저장 기능을 모두 유지할 것.
- 기본 Material 3 컨트롤(`FilledButton`, `OutlinedButton`, `AlertDialog`, `AppBar` 등)을 다시 도입하지 말 것.
- 파괴적 Git 명령(`reset --hard`, `force push` 등) 금지.

[작업 항목]
1. **Git 안전 보존 & 증거 이미지 정리 (가장 먼저 수행)**:
   - 지금까지 미커밋 상태인 UI-Sprint 1~3 및 2.5D 캠퍼스/도감 작업이 유실되지 않도록 먼저 논리적 단위로 안전하게 커밋한다.
   - `docs/visual-evidence/`가 ~95MB로 비대해졌으므로, 저장소에는 최신 대표 라운드만 남기거나(또는 임시 캡처 패턴을 `.gitignore` 처리하고 대표 비교 이미지만 유지) 저장소 용량을 정리한다.

2. **P0-1. 밝은 전장 위 데미지 팝업(`DamagePopup`) 가독성 수정** (`lib/ui/widgets/combat_fx.dart`, `arena_lane.dart`):
   - 현재 `-3 약점` / `-1 저항` 텍스트가 어두운 테마 시절 색상이라 밝은 잔디·빨간 버그 몸체 위에서 뭉개진다.
   - 크림/화이트 칩 배지(또는 선명한 밝은 외곽선 + 고대비 텍스트)로 교체하고, 적 스프라이트 및 HP바와 겹치지 않도록 머리 위 오프셋을 충분히 올려 즉시 읽히게 수정한다.

3. **P0-2. 모바일 세로(`360×800`) 소품/라벨 겹침 및 가로(`844×390`) 티커 잘림 수정**:
   - `lib/ui/widgets/launch_scenery.dart`: 모바일 세로에서 `C · 실행` 포탑 패드와 겹치는 나무(`(.67, .90)`)를 안전 영역으로 이동하고, 소품·포탑 소켓·경로·라벨 간 충돌 검사(또는 안전 배치 좌표)를 적용한다.
   - `B · 검토` 라벨이 강물/포탑 포신과 겹치지 않고, 진입 포털에서 막 나온 적의 HP바가 포털 아치에 가리지 않도록 위치/여백을 조정한다.
   - `lib/ui/widgets/status_message.dart`: 모바일 가로 우측 패널에서 `1단계 시작: 초록`처럼 글자가 잘리는 문제를 수정한다(`compact` 적용, `maxLines: 1`, `TextOverflow.ellipsis` 또는 2줄 안전 높이).
   - 같은 파일의 구버전 튜토리얼 문구(`왼쪽 진입문에서 오른쪽 본부로 이어지는 세 길...`)를 현재 2.5D 캠퍼스 구조(`여섯 진입구에서 중앙 릴리스 본부로 이어지는 세 경로...`)에 맞게 정비한다.

4. **P0-3. 인게임 2.5D 캠퍼스 전장 밀도 보강 (타이틀 콘셉트 아트와 괴리 축소)**:
   - `launch-campus.webp` 콘셉트 아트와 비교해 인게임 전장이 너무 휑하지 않도록 `launch_scenery.dart` 및 `launch_map.dart`를 보강한다.
   - 추가 요소: 시냇물 위 작은 나무 다리, 벚꽃나무 + 꽃밭 화단 디테일, 바위/덤불 군집, 하단 워크숍/공장 건물 디테일(지붕/굴뚝/창문), 잔디 언덕 등고선·명암.
   - 모든 추가 소품은 **전투 가독성을 해치지 않고 포탑·경로·적과 겹치지 않는 외곽/안전 구역**에만 배치하며, 스테이지별 무드 틴트와 자연스럽게 어울리게 한다.

5. **P0-4. 스테이지 선택·결과 화면 배경 보강**:
   - `CampaignPage` / `StageScreen` / `ResultScreen`의 넓은 단색 연두 여백에 은은한 캠퍼스 등고선/미세 지형 패턴을 추가해 화면이 비어 보이지 않게 마감한다.
   - 결과 화면은 전장 위 딤/블러 디브리프 감각 또는 꽉 찬 상용 레이아웃으로 시각적 중심감을 강화한다.

6. **P1-1. 밝은 2.5D 캠퍼스 톤에 맞는 오디오 리마스터링** (`scripts/generate_game_audio.py`, `assets/audio/`):
   - 기존 어두운 사이버 톤의 단조로운 사인파 16초 루프(`uplink.wav`)를 밝고 경쾌한 2.5D 타워 디펜스 톤(따뜻한 코드 진행, 통통 튀는 베이스·퍼커션, 덜 피로한 24~32초 루프)으로 리마스터링한다.
   - 효과음(배치, 강화, 발사, 약점 명중, 처치, 누출 경보, 웨이브, 승리/패배)도 밝은 토이-테크 질감으로 다듬고, 기존 오디오 테스트·웹/macOS 재생 호환성을 유지한다.

[완료 및 검증 조건]
- 모바일 세로 소품-포탑 비중첩 및 모바일 가로 상태 티커 무잘림 회귀 테스트를 추가한다.
- 아래 명령을 모두 실행해 통과를 확인한다:
  1) `fvm flutter analyze`
  2) `fvm flutter test`
  3) `fvm flutter test test/visual_capture_test.dart --dart-define=CAPTURE=true --dart-define=ROUND=polish`
  4) `fvm flutter build web --release --no-web-resources-cdn`
- `polish-*` 데스크톱(`1280×900`), 모바일 세로(`360×800`), 모바일 가로(`844×390`) 캡처 이미지를 직접 육안 검수해 P0 결함 4건이 모두 해결됐는지 확인하고, `docs/PRODUCTION_ROADMAP.md`의 `Phase 8`을 갱신한 뒤 깔끔하게 커밋해 보고해줘.
```
