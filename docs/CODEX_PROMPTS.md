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
