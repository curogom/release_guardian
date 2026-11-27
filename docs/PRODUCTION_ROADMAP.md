# 릴리스 가디언 — 상용 출시 로드맵 및 검수 체크리스트

- 작성일: 2026-11-23
- 기준 환경: Flutter `3.50.1` (FVM), Dart `^3.14.0`, `material_ui: ^1.1.0`
- 대상 저장소: `/Users/curogom/dev/release_guardian`
- 관련 문서: [CODEX_HANDOFF.md](CODEX_HANDOFF.md) · [CONTENT_EXPANSION_PLAN.md](CONTENT_EXPANSION_PLAN.md) · [SCENARIO.md](SCENARIO.md) · [VISUAL_REVIEW.md](VISUAL_REVIEW.md) · [UI_OVERHAUL_SPEC.md](UI_OVERHAUL_SPEC.md) · [CODEX_PROMPTS.md](CODEX_PROMPTS.md)

---

## 1. 기준 시점(2026-11-23) 현황 요약

### 완료된 항목 (MVP 프로토타입)
- `lib/game.dart`: UI 독립적 결정론적 3레인 디펜스 시뮬레이션 (`테스트`/`리뷰`/`샌드박스`, 크레딧, 상성 피해, 3웨이브, 승패·재시작).
- `lib/main.dart`: 네온 회로(`_CircuitPainter`) 전장, 유형별 위협 문양/색상, 릴리스 서버 도착지, 360px 고정 하단 컨트롤, 모션 줄이기 토글.
- 검증 통과:
  - `fvm flutter analyze` → 이슈 없음
  - `fvm flutter test` → 11개 통과 (캡처 전용 1개는 기본 실행 시 skip)
  - `fvm flutter build web --release --no-web-resources-cdn` → 성공

### 확인된 결함 및 상용화 격차
1. **UI / 연출 버그 (실제 캡처 확인)**
   - **방어 장비 라벨 겹침**: `lib/main.dart`(`_lane` 및 `_CircuitPainter`)에서 육각 프레임 하단 선과 `테스트`/`리뷰`/`샌드박스`/`배치` 텍스트가 겹침.
   - **허공 사격 및 타깃 불일치**: `_run()`이 `step()` 이전 상태를 `take(1)`로 스냅샷해 `_shots`를 계산하므로, 처치 직후 `CLEAR` 레인에 사격선이 남고 엔진의 최전방 타깃팅과 어긋날 수 있으며 사격선 Y좌표가 52로 고정되어 2행 위협을 빗나감.
   - **모바일 상태창 잘림**: 360×800 화면에서 하단 상태 메시지 박스가 `bottomNavigationBar`에 반쯤 가려짐.
   - **불필요한 리페인트**: `_CircuitPainter.shouldRepaint`가 항상 `true` 반환.
2. **게임성 / 콘텐츠 부족**
   - 총 플레이 타임이 18틱(약 7.2초)에 불과하며, 레인별 고정 위협 유형이라 정석 배치 후 크레딧 28이 남는 단일 해법 구조.
   - `docs/SCENARIO.md`에 기획된 4단계 튜토리얼, 웨이브 스토리 문구, 엔딩 메시지가 미구현.
3. **상용 필수 요소 부재**
   - 사운드(BGM/SFX) 및 햅틱 전무, 60fps VFX/피격·파괴·누출 연출 부재.
   - 로컬 저장(설정/기록/해금), 키보드 단축키, 크로스플랫폼 한글 폰트 번들 미적용(`Apple SD Gothic Neo` 하드코딩).
   - Git 커밋 0건(초기 스테이징 + 작업 트리 혼재), `com.example.releaseGuardian` 번들 ID, 기본 Flutter 아이콘, 웹 로딩/OG 메타태그, CI/CD 미구성.

---

## 2. 상용 출시 작업 백로그 (Phase 0 ~ Phase 7)

> 상태 표기: `[ ]` 미착수 · `[~]` 진행 중 · `[x]` 완료 (검수 통과)

### Phase 0. 저장소 정리 및 아키텍처 정비
- [x] **T0-1. Git 베이스라인 정리 및 브랜치 전략 수립**
  - 범위: 초기 커밋/작업 트리 정리, `docs/visual-evidence/` 관리 규칙 확정, `.gitignore` 점검
  - 완료 조건: `git status` 클린, `fvm flutter analyze && fvm flutter test` 통과
- [x] **T0-2. `lib/main.dart` (1,077줄) 계층·모듈 분리**
  - 범위: `lib/engine/`, `lib/state/`, `lib/ui/theme/`, `lib/ui/widgets/`로 분리 (기능·키·규칙 100% 보존)
  - 완료 조건: 기존 11개 테스트 전체 통과, 파일별 단일 책임 확보
- [x] **T0-3. 엔진 전투 이벤트(`StepResult`) 도입**
  - 범위: `lib/game.dart`의 `step()`이 사격 대상, 피해량, 상성 여부, 처치, 누출, 웨이브 전환, 획득 크레딧을 구조화된 결과로 반환
  - 완료 조건: 기존 결정론적 규칙/테스트 유지 + UI가 엔진 이벤트만으로 사격선/피드백 렌더링

### Phase 1. 현재 UI/렌더링 결함 수정 (P0 버그 픽스)
- [x] **T1-1. 방어 슬롯 라벨 겹침 및 사격선 좌표 정합성 수정**
  - 범위: 육각 프레임 외부 하단으로 장비명 배치, 사격선 끝점 Y좌표를 타깃 위협의 실제 행과 일치, 처치/일시정지/종료 시 잔상 제거
  - 완료 조건: 데스크톱(1280×900)·모바일(360×800) 캡처 재검증 0결함 + 기하/상태 회귀 테스트 추가
- [x] **T1-2. 모바일 뷰포트 여백 및 `_CircuitPainter` 리페인트 최적화**
  - 범위: 360×800에서 상태 메시지 박스가 하단 컨트롤 바에 가려지지 않도록 레이아웃/여백 조정, `shouldRepaint`에 실제 변경 필드 비교 구현
  - 완료 조건: 360×800 첫 화면/전투/다중 위협/승패 캡처에서 잘림 없음, 기존 모바일 테스트 통과

### Phase 2. 게임성 확장 및 밸런싱
- [x] **T2-1. 전략적 깊이 강화 (경제·전술 리디자인)**
  - 범위: 후반 웨이브 레인별 혼합 위협 도입, 장비 업그레이드(Lv.1~3) 또는 철거/교체 부분 환불, 긴급 액티브 스킬(예: 롤백/핫픽스/슬로우) 중 핵심 메커니즘 도입
  - 완료 조건: 1판 플레이 타임 2~5분 이상, 남는 크레딧의 유의미한 소비처 존재, 밸런스 시뮬레이션 단위 테스트 통과
- [x] **T2-2. 스테이지·난이도·모드 및 스코어 시스템 확장**
  - 범위: 데이터 주도(JSON/Dart 테이블) 3~5개 시나리오 스테이지 + 난이도(표준/하드코어) 또는 무한 웨이브 모드, 클리어 등급(S/A/B/C 또는 별 1~3개) 및 결과 통계
  - 완료 조건: 모든 스테이지의 클리어 가능성/패배 조건을 검증하는 자동화 테스트 통과
- [x] **T2-3. 시나리오·4단계 인터랙티브 튜토리얼 구현**
  - 범위: `docs/SCENARIO.md`의 4단계 튜토리얼(경로 → 테스트 배치 → 첫 웨이브 → 상성/도구 소개), 웨이브 스토리 문구, 패배 원인 요약, 스킵/다시 보기 지원
  - 완료 조건: 위젯 테스트로 튜토리얼 완주 및 스킵 흐름 검증

### Phase 3. 상용급 게임 필(Game Feel), 사운드, 아트
- [x] **T3-1. 60fps 애니메이션 루프 및 전투 VFX 강화**
  - 범위: `Ticker` 기반 연출, 투사체 꼬리 감쇠, 배치 펄스, 약점·저항 피해 팝업, 피격 플래시·파괴 파편, 누출 시 전장 흔들림과 붉은 가장자리. 기존 투사체의 궤적과 발사·도착 타이밍을 유지한다.
  - 완료 조건: 모션 ON/OFF 회귀 테스트 및 60fps 동작 확인
- [ ] **T3-2. 오디오 시스템(BGM/SFX) 및 모바일 햅틱**
  - 범위: 경량 오디오 연동(웹 Autoplay 정책 대응 포함), 핵심 이벤트 SFX(선택/배치/교체/발사/약점 타격/처치/누출/웨이브 클리어/승패) + 루프 BGM + 음소거/볼륨 제어 + 모바일 `HapticFeedback`
  - 완료 조건: 웹/macOS 실행 시 오디오 에러·리소스 누수 없음, 테스트 환경 안전 모킹
  - 진행: 구현과 Chrome 실플레이 검증을 완료했다. macOS 앱의 실제 전투 사운드, 장시간 리소스 검증 및 모바일 실기기 햅틱 확인이 남았다.
- [ ] **T3-3. 커스텀 비주얼 에셋 및 크로스플랫폼 한글 폰트 번들링**
  - 범위: 전장의 형태를 유지하면서 위협·장비·코어의 벡터 아트를 보강하고 Noto Sans KR 서브셋을 번들링한다.
  - 완료 조건: macOS/Windows/Linux/모바일 브라우저에서 동일한 한글 타이포그래피 렌더링
  - 진행: 아트와 [한글 서브셋](ASSET_LICENSES.md)을 적용하고 macOS의 위젯 캡처와 Chrome에서 검수했다. Windows, Linux 및 모바일 브라우저의 직접 확인이 남았다.

### Phase 4. 메타 UX, 영속성, 접근성 및 조작성
- [x] **T4-1. 전체 화면 플로우 구축**
  - 범위: 타이틀 화면 → 스테이지 선택/기록 → 전투 → 결과 리포트 → 다음 스테이지/재도전/메인, 상성 도감(Help/Codex), 설정 모달(사운드/모션/배속 `1x·2x`/튜토리얼 초기화/라이선스)
  - 완료 조건: 전 화면 전환 및 뒤로가기/재시작 흐름 위젯 테스트 통과
- [x] **T4-2. 로컬 저장소 연동**
  - 범위: `shared_preferences` 등으로 스테이지 해금, 최고 점수/등급, 사운드·모션·배속 설정, 튜토리얼 완료 여부 저장
  - 완료 조건: 저장/복원 단위 테스트 및 브라우저 새로고침 후 상태 유지 확인
- [x] **T4-3. 키보드 단축키 및 접근성(a11y) 완성**
  - 범위: 키보드 조작(`1/2/3` 도구, `Q/W/E` 또는 `A/S/D` 레인 배치, `Space` 시작/일시정지, `R` 재시작, `M` 음소거, `F` 배속), 색맹 대응 형태/아이콘 구분, `Semantics` 정비, 시스템 텍스트 스케일(1.5x~2.0x) 대응
  - 완료 조건: 키보드 전용 플레이 테스트 및 고배율 텍스트 스케일 오버플로우 0건

### Phase 5. 브랜딩, 플랫폼 패키징, 배포 자동화
- [x] **T5-1. 브랜딩 및 플랫폼 메타데이터 교체**
  - 범위: 전용 앱 아이콘/파비콘/PWA 마스크 아이콘, `macos/Runner/Configs/AppInfo.xcconfig` 번들 ID(`com.example.*` 제거)·앱명·저작권 교체, `web/index.html` 로딩 화면·`viewport-fit=cover`·Open Graph 메타태그 추가. (모바일 출시 시 `ios`/`android` 타깃 추가)
  - 완료 조건: 릴리스 빌드 메타데이터·아이콘·manifest 검증 완료
- [ ] **T5-2. CI/CD 및 배포 파이프라인 구축**
  - 범위: GitHub Actions(`analyze`, `test`, `build web --release`), 웹 호스팅 자동 배포 설정, macOS 코드사이닝·공증(Notarization) 문서화
  - 완료 조건: CI 워크플로 그린 통과 및 프리뷰/프로덕션 배포 URL 동작 확인
  - 진행: GitHub Actions, PR 프리뷰 아티팩트, 선택적 Pages 배포를 로컬에 구성했다. 원격 저장소 연결, 원격 CI 및 운영 주소 확인과 서명·공증 실행이 남았다. [릴리스 절차](RELEASE.md)
- [x] **T5-3. 운영·법적 기본 요소**
  - 범위: 앱 내 버전 표시, 오픈소스 라이선스(`showLicensePage`), 로컬 게임/개인정보 미수집 안내, 전역 에러 바운더리(`FlutterError.onError`, `PlatformDispatcher.instance.onError`)
  - 완료 조건: 설정 화면에서 버전·라이선스·안내 접근 가능

### Phase 6. 상용 출시 전 최종 QA
- [ ] **T6-1. 실기기·크로스브라우저 수동 QA 및 성능 프로파일링**
  - 범위: Chrome/Safari/Firefox(데스크톱), iOS Safari, Android Chrome, macOS 네이티브 빌드 수동 플레이, 초기 로딩 시간·번들 크기·60fps·오디오 지연·화면 회전 점검
  - 완료 조건: 크리티컬/메이저 버그 0건, 아래 릴리스 게이트 체크리스트 전부 통과
  - 진행: 데스크톱 Chrome·Safari·정식 Firefox, iPhone Safari 시뮬레이터, Android Chrome 에뮬레이터에서 전투 결과와 재도전을 확인했다. 모바일 실기기 검수와 macOS 장시간 플레이·성능 검수가 남았다.
  - 검수 환경별 재현 단계와 성능 기록 방법은 [출시 검수 체크리스트](RELEASE_CHECKLIST.md)에 정리했다.

### Phase 7. 상용 게임급 UI/UX 전면 개편 (프로토타입 탈피 트랙 · 상세: [UI_OVERHAUL_SPEC.md](UI_OVERHAUL_SPEC.md))
- [x] **UI-1. 전용 게임 디자인 시스템 & 풀스크린 전투 HUD + 인라인 포탑 조작**
  - 범위: `tactical_kit.dart` 커스텀 UI 키트(컷-코너 패널/버튼/세그먼트 바/전술 모달/앰비언트 배경), 기본 Material 3 컨트롤 제거, 3단 헤더 폐기 및 무스크롤 풀뷰포트(`1280×900` / `360×800` / `844×390`), `1x/2x` 배속 & 핫픽스 상시 노출, `전술 관리` 팝업 폐기 → 포탑 직접 클릭 인라인 팝오버
  - 완료 조건: 3개 뷰포트 캡처에서 무스크롤·비겹침·기본 Material 미노출 확인 + 회귀 위젯 테스트 통과
- [x] **UI-2. 전장 아트 고도화 & 웨이브 예고**
  - 범위: `TurretPainter` Lv.1~3 외형 진화 + 발사 반동/머즐 플래시, 도구별 3종 고유 투사체, 스테이지별 무드 팔레트, 도로 방향 셰브론 & 핫픽스 냉각 필드, 레인 진입구 위협 예고 배지, 적 언더글로우·HQ 코어 펄스
  - 완료 조건: Lv.1~3 비교·스테이지 무드·위협 예고 캡처 육안 검수 통과 + 모션 줄이기 호환 검증
- [x] **UI-3. 타이틀 · 작전 파이프라인 노드맵 · 시네마틱 결과 · 전술 도감/설정**
  - 범위: 라이브 디오라마 타이틀(`출격/이어하기` CTA), 연결된 작전 파이프라인 노드맵 + 브리핑 패널, 등급 스탬프/점수 카운트업/신기록 결과 화면, 시각 상성 매트릭스 도감 & 전술 설정 모달
  - 완료 조건: 전 화면 캡처 육안 검수 + Chrome 풀 플레이 검증 통과

### Phase 8. 출시 마감 폴리싱 (2.5D 캠퍼스 결함 수정 · 오디오 톤 매칭 · Git 정리)
- [x] **P0-0. 선행 작업 보존과 비주얼 증거 정리**
  - UI·캠퍼스·도감 변경은 `644c4ee`에 보존했다. 이전 캡처 210장을 별도 ZIP으로 검증·보관하고 비교 화면 3장과 마감 화면 12장을 추적한다.
- [x] **P0-1. 밝은 전장에서 약점·저항 판독 개선**
  - 크림색 배지를 적과 HP바 위로 띄웠다. 세 해상도에서 `-3 약점`과 `-1 저항`을 각각 확인했다.
- [x] **P0-2. 모바일 소품·포탑·라벨 배치와 가로 티커 수정**
  - 360×800에서 포탑과 소품·라벨이 분리되고 첫 적 HP바가 포털 아치 밖에 표시된다. 844×390의 1.5배 글자에서도 첫 웨이브 문구가 두 줄에 들어온다. 튜토리얼 문구를 캠퍼스의 여섯 진입구와 세 경로에 맞췄다.
- [x] **P0-3. 캠퍼스 지형과 소품 보강**
  - 다리, 벚꽃, 화단, 바위와 덤불, 워크숍을 추가했다. 경로, 포털, 포탑, 라벨 영역을 피해 배치하고 잔디 등고선과 스테이지 색조를 더했다.
- [x] **P0-4. 스테이지 선택과 결과 화면 마감**
  - 작전 맵에 등고선을 적용하고 결과 패널 뒤에 흐림 처리한 캠퍼스 배경을 넣었다. 844×390에서 작전 개시와 재도전 버튼을 첫 화면에서 확인했다.
- [x] **P1-1. 밝은 캠퍼스 톤 오디오 리마스터링**
  - 30초 루프 1개(`uplink.m4a`, 64kbps AAC, 255KB — 기존 1.4MB WAV 대비 82% 경량화)와 효과음 WAV 13개를 합성했다. Chrome 실전에서 Web Audio의 배경음·효과음 동작을 확인했고, `uplink.m4a`의 macOS `AVAudioPlayer` 30.0초 로드와 `verify_web_release.py` 자산 검증을 통과했다.
- [x] **P2-1. 미세 디테일링 마감 (모바일 가로 티커 어절 보정 + BGM 경량화)**
  - `StatusMessage`(`wrapCompact`) 좌우 패딩(`6px`)·폰트(`10px`) 보정으로 `844×390` 가로 전투 티커의 한국어 어절 중간 끊김(`초록불 / 의 함정`)을 `초록불의 / 함정`으로 개선했다.
  - `uplink.wav`(1.4MB)를 `uplink.m4a`(255KB)로 전환해 `assets/audio/` 전체 용량을 `1.6MB → 528KB`로 줄였다. 세부 맥락은 [CODEX_HANDOFF.md](CODEX_HANDOFF.md)에 기록했다.
- [x] **P2-2. 방안 A — 풀 2.5D 페인티드 베이스 맵 + 3D 토이 스프라이트 전면 통합**
  - 키 아트(`launch-campus.webp`)와 동일한 3D 토이 화풍의 전용 와이드(`1376×832`)·세로(`768×1376`) 베이스 맵 2종 및 투명 WebP 스프라이트 16종(포탑 3 + 코어 1 + 빌런 12)을 생성·통합해 키 아트와 인게임 전장의 시각 간극을 해소했다.
- [x] **P2-3. 웹 정합성 보정 · 친절한 튜토리얼 · 배치 추천 가이드 · 한/영 다국어(i18n)**
  - `LaunchMap.mapScale`·`imageRect` 1:1 고정 및 받침대 바닥 앵커(`socket.dy - turretSize * 0.66`), 울트라와이드 블러 여백 블렌딩으로 `1920×1080`·`1280×900`·`360×800`·`844×390` 전 해상도 스프라이트 정합성을 확보했다.
  - 포털 하단 3D 버그 예고 배지(`VillainSprite`), 선택 포탑 기준 황금빛 `추천 ✓`/`MATCH ✓` 소켓 강조, 2단계 `↓ 여기에 테스트 배치!` 콜아웃과 4단계 시각 상성 띠로 진입 장벽을 해소했다.
  - `lib/l10n/app_strings.dart` 기반 한/영 전체 다국어 지원과 타이틀·설정 즉시 전환 및 로컬 저장을 구현했다.

- [x] **P2-4. iOS·Android 기기별 UI QA 및 폴더블/듀얼스크린(Galaxy Z Fold · iPhone Duo) 레이아웃 대응**
  - iOS 6종(iPhone 16e/17 Pro/Pro Max, iPad mini/Pro + 실 iOS 26.0 시뮬레이터 Safari), Android 3종(Galaxy S24, Pixel 9 Pro 세로/가로), 폴더블/듀얼스크린 4종(Galaxy Z Fold 커버·펼침·Flex 테이블탑, iPhone Duo 수직 힌지) 전수 UI QA를 자동화([test/device_qa_capture_test.dart](../test/device_qa_capture_test.dart))하고 육안 검수를 마쳤다.
  - iPhone 17 Pro 가로 타이틀 화면 SafeArea 버튼 잘림, 세로 우상단 포털 배지 근접, 상단 포털 아치 크롭을 수정했다.
  - `lib/ui/widgets/foldable_layout.dart` 기반 `DisplayFeature` 힌지 회피 2-Pane(iPhone Duo 수직 분할) 및 테이블탑(Galaxy Z Fold Flex 수평 분할) 전용 전술 UI를 실제 구현·검증했다.

- [x] **P2-5. 범용 한글/영문 폰트(`Pretendard v1.3.9`) 전환 & 콘텐츠 확장 계획 수립**
  - 협소 서브셋 `GuardianKR`(899자, 신규 13글자 누락 위험)을 무수정 오픈소스 `Pretendard Regular/Bold`(SIL OFL 1.1, 현대 한글 11,172자 전체 + 라틴/기호)로 교체하고 [test/font_coverage_test.dart](../test/font_coverage_test.dart) 및 `verify_web_release.py` 검증을 추가했다.
  - `v0.3.0 ~ v1.0.0` 콘텐츠 확장 설계를 [CONTENT_EXPANSION_PLAN.md](CONTENT_EXPANSION_PLAN.md)에 정리했다.

Flutter 3.50.1(FVM)에서 정적 분석, 전체 테스트 85개, `polish` 및 13개 기기 `device-qa` 캡처 테스트, 웹 릴리스 빌드 및 `verify_web_release.py`가 모두 통과했다. [해상도별 캡처](visual-evidence/README.md)

---

## 3. 스프린트 실행 계획

| 스프린트 | 포함 태스크 | 목표 산출물 |
| --- | --- | --- |
| **Sprint 1 (기반 안정화)** | `T0-1`, `T0-2`, `T0-3`, `T1-1`, `T1-2` | 클린 Git 히스토리, 모듈화된 코드, 엔진 이벤트 기반 렌더링, 기존 캡처 결함 0건 |
| **Sprint 2 (게임성·콘텐츠)** | `T2-1`, `T2-2`, `T2-3` | 2~5분 플레이 전략 루프, 다중 스테이지/등급, 4단계 인터랙티브 튜토리얼 |
| **Sprint 3 (게임 필·아트·사운드)** | `T3-1`, `T3-2`, `T3-3` | 60fps VFX/피격 연출, BGM/SFX/햅틱, 커스텀 벡터 아트, 한글 폰트 번들 |
| **Sprint 4 (출시 마감·QA)** | `T4-1` ~ `T4-3`, `T5-1` ~ `T5-3`, `T6-1` | 메타 UI, 로컬 저장, 단축키/접근성, 브랜딩/CI/배포, 크로스브라우저·실기기 QA |
| **UI-Sprint 1** | `UI-1` | 풀뷰포트 전장, 전술 HUD, 인라인 포탑 조작 |
| **UI-Sprint 2** | `UI-2` | 포탑·투사체 변형, 전장 색상, 위협 예고 |
| **UI-Sprint 3** | `UI-3` | 출격, 작전 맵, 결과, 상성 도감·설정 |
| **Polish (출시 마감)** | `P0-0` ~ `P0-4`, `P1-1` | Git 안전 커밋, 데미지 팝업·모바일 겹침/잘림 수정, 2.5D 캠퍼스 밀도 보강, 밝은 톤 사운드 |

---

## 4. 추후 검토(Review) 체크리스트

각 스프린트 종료 시 아래 항목을 기준으로 검수하고 통과 여부를 기록합니다.

### 공통 자동 검증 명령
```sh
cd /Users/curogom/dev/release_guardian
fvm flutter analyze
fvm flutter test
fvm flutter test test/visual_capture_test.dart --dart-define=CAPTURE=true --dart-define=ROUND=review
fvm flutter build web --release --no-web-resources-cdn
```

### 스프린트 검수 기록표

| 항목 | Sprint 1 | Sprint 2 | Sprint 3 | Sprint 4 |
| --- | --- | --- | --- | --- |
| `fvm flutter analyze` 이슈 0건 | [x] | [x] | [x] | [x] |
| `fvm flutter test` 전체 통과 | [x] | [x] | [x] | [x] |
| `build web --release` 성공 | [x] | [x] | [x] | [x] |
| 실제 캡처 이미지 육안 검수 (1280×900 / 360×800) | [x] | [x] | [x] | [x] |
| 브라우저(`chrome`) 수동 플레이 확인 | [x] | [x] | [x] | [x] |
| 모션 줄이기(Reduced Motion) 동작 확인 | [x] | [x] | [x] | [x] |
| 신규 테스트 및 문서(`README.md`, `PRODUCTION_ROADMAP.md`) 갱신 | [x] | [x] | [x] | [x] |

2026-11-23 Sprint 1 검수. 초기 인덱스는 `cab9292`, 인계 작업 트리는 `768ea61`에 보존했다. FVM Flutter 3.50.1에서 분석 이슈 0건, 일반 테스트 17개 통과(캡처 전용 1개 기본 스킵), `ROUND=sprint1` 캡처 테스트 1개 통과 및 PNG 10장 생성, 웹 릴리스 빌드 성공. Chrome에서 장비 배치와 웨이브 사이 재배치를 진행해 무결성 8의 승리를 확인했다.

- 데스크톱 전투 (`sprint1-desktop-combat.png`)와 일시정지 (`sprint1-desktop-paused.png`)에서 장비 라벨이 육각 프레임 아래에 놓이고, 사격선이 실제 표적에만 연결됨을 확인했다. 두 번째 행 좌표와 처치 직후 잔상은 회귀 테스트로 검증했다.
- 360px 다중 위협 (`sprint1-mobile-crowded.png`), 승리 (`sprint1-mobile-win.png`), 패배 (`sprint1-mobile-loss.png`)에서 세 레인, 하단 상태 메시지, 조작 버튼을 확인했다. 모션 줄이기 동작은 위젯 테스트로 검증했다.
- 완료 커밋 `dcca664`를 별도 작업 트리에서 재현했다. FVM Flutter 3.50.1로 분석 이슈 0건, 테스트 17개 통과와 캡처 전용 1개 스킵, Sprint 1 캡처 10장 및 웹 릴리스 빌드를 확인했다. 새 1280×900·360×800 이미지에서 프레임과 장비명 간격, 일시정지·빈 레인의 사격선 제거, 모바일 상태 메시지 가시성을 확인했다.

Sprint 1 후속 전장 개편은 `battlefield-rework` 브랜치에 기록했다. 세 길을 단일 릴리스 본부에 연결하고, 유형별 몬스터가 걸어오는 동안 길 옆 포탑의 투사체가 날아가도록 했다. 기존 틱, 웨이브, 상성, 크레딧과 승패 규칙을 유지했다. 발사 (`battlefield-desktop-combat.png`), 명중 (`battlefield-desktop-impact.png`), 본부 문 접근 (`battlefield-mobile-gate-approach.png`), 무결성 감소 (`battlefield-mobile-breach.png`)를 위젯 플레이 프레임으로 검수했다.

개편 브랜치에서 FVM Flutter 3.50.1로 분석 이슈 0건, 일반 테스트 18개 통과(캡처 전용 1개 기본 스킵), `ROUND=battlefield` 캡처 테스트 1개 통과 및 PNG 14장 생성, 웹 릴리스 빌드 성공을 확인했다. 전장 개편과 후속 명중·이름표 수정 모두 Chrome에서 승패까지 직접 확인했다.

### Sprint 2 검수

후속 전장과 명중·이름표 보완(`f74c381`)을 바탕으로 네 가지 작전과 표준·하드코어를 추가했다. 후반에 길마다 다른 적이 섞이며, 상성에 맞춘 교체, Lv.3까지 강화, 교체·철거 시 투자액 절반 환불, 6크레딧 핫픽스를 쓸 수 있다. 별도의 **빠른 훈련**으로 기존 짧은 웨이브도 플레이할 수 있다.

- 네 작전의 두 난이도 모두에서 대응 배치로 승리하고 무방어로 패배하는 것을 자동 검증했다. 승리한 작전의 전투 시간은 대기와 일시정지를 빼고 2분 03초~2분 36초였다. 초기 Lv.1 고정 배치는 표준의 네 작전에서 모두 패배했다.
- 첫 배포는 경로 확인, 테스트 배치, 첫 웨이브, 상성 안내 순서로 진행한다. 스테이지 선택에서 튜토리얼 다시 보기를 제공한다. 결과 점수는 차단 수 × 100 + 남은 무결성 × 150이며, 소비 크레딧은 설치·교체·강화·핫픽스에 사용한 총액이다. 패배 결과에는 결정적인 침입의 경로와 오류명을 표시한다.
- FVM Flutter 3.50.1에서 분석 이슈 0건, 일반 테스트 45개 통과(기본 캡처 전용 1개 스킵), 웹 릴리스 빌드에 성공했다. `--dart-define=SPRINT_2=true --dart-define=ROUND=sprint2` 캡처 테스트로 PNG 11장을 생성했다.
- 1280px 후반 혼합 웨이브 (`sprint2-desktop-mixed-wave.png`), 360px 명중 장면 (`sprint2-mobile-impact.png`), 전술 관리 (`sprint2-mobile-tactics.png`), 승리 리포트 (`sprint2-mobile-win.png`), 패배 원인 (`sprint2-mobile-loss.png`)에서 전장 및 조작과 결과 배치를 확인했다.
- Chrome에서 첫 배포 표준의 튜토리얼을 마치고 포탑 강화와 핫픽스를 직접 사용했다. 무결성 8/8, S등급 10,700점, 차단 95건, 소비 49크레딧으로 완주했다. 긴급 보안 패치 하드코어를 선택해 무방어로 진행했을 때 무결성 0/6과 마지막 침입 원인을 확인했다.

### Sprint 3 검수

Sprint 2 기준점 `a23c08b`의 세 길, 본부, 몬스터 이동, 투사체 타이밍과 전투 엔진을 유지했다. 명중에는 피해량과 약점·저항을 표시하고 파괴 위치에는 파편을 남긴다. 효과음 재생 시점은 발사, 명중, 본부 도착에 맞췄다. [Chrome 자동재생 정책](https://developer.chrome.com/blog/autoplay?hl=en)

- MacBook의 Chrome에서 빠른 훈련을 직접 플레이해 상성 배치로 코어 8/8 승리, 리뷰 포탑 한 개로 코어 0/8 패배를 확인했다. 약점·저항 숫자, 파괴 파편, 본부 누출의 붉은 효과, 음소거와 두 음량 슬라이더를 확인했다.
- 로컬 검수 스크립트로 Chrome이 실제 믹싱한 오디오를 기록했다. 재생 중인 AudioContext에서 루프 BGM, 발사음, 일반·약점 타격음, 파괴음, 누출 경보와 승패음을 확인했다. 승리 플레이에서 화면을 그린 995개 프레임의 브라우저 프레임 콜백 간격은 중앙값 8.3ms, 95백분위 9.8ms였다. 수치는 이 맥북의 Chrome 세션에서 측정했다.
- 분석 이슈 0건, 일반 테스트 50개 통과(캡처 전용 1개 기본 스킵), 웹 릴리스와 macOS 디버그 빌드 성공. macOS 앱의 Flutter 엔진 시작과 번들 WAV 14개의 별도 AVAudioPlayer 로드, BGM 루프와 정지를 확인했다.
- `--dart-define=CAPTURE=true --dart-define=SPRINT_3=true --dart-define=ROUND=sprint3`로 PNG 16장을 생성했다. 1280px 저항 피해 (`sprint3-desktop-resist.png`), 360px 명중 (`sprint3-mobile-impact.png`), 파괴 (`sprint3-mobile-destroy.png`), 누출 (`sprint3-mobile-breach-vfx.png`), 소리 설정 (`sprint3-mobile-audio-settings.png`)
- 같은 Flutter SDK로 CDN 리소스를 끈 웹 빌드의 전체 파일 크기는 Sprint 2의 42,106,182바이트에서 43,971,978바이트로 늘었다. 증가량은 1,865,796바이트이며, 그중 에셋 디렉터리의 증가량은 1,806,916바이트다.

### Sprint 4 검수

- Chrome에서 타이틀부터 첫 배포 표준을 플레이해 코어 8/8, S등급 10,700점, 차단 95건, 소비 43크레딧으로 승리했다. 결과에서 해금된 막판 수정 러시에 입장해 무방어 패배 원인과 코어 0/8을 확인하고, 재도전으로 동일 스테이지의 초기 상태에서 포탑을 다시 배치하고 전투를 시작했다.
- Chrome 새로고침 후 첫 배포 최고 기록과 막판 수정 러시 해금, 튜토리얼 완료, 배경음 20%, 모션 줄이기 및 2배속이 복원됐다. Chrome 뒤로가기로 전장에서 스테이지 목록으로 이동했고, 설정에서 버전과 라이선스 목록을 확인했다. 설정과 진행은 브라우저 또는 macOS 로컬 저장소를 사용한다. [SharedPreferencesAsync](https://pub.dev/documentation/shared_preferences/latest/shared_preferences/SharedPreferencesAsync-class.html)
- Sprint 3 기준점 `21e2c4d`의 엔진과 아트, 오디오 에셋을 유지했다. Chrome 전투에서 투사체, 피격 숫자와 파괴 파편을 확인했다. 로컬 계측으로 배경음 루프와 타격·파괴음의 실제 오디오 출력을 확인했으며, 2배속에서 첫 발사음과 명중음 간격은 118~121ms였다. 두 번째 웨이브 녹음 중 화면을 그린 3,125개 프레임의 브라우저 프레임 콜백 간격은 중앙값 8.3ms, 95백분위 9.8ms였다. 측정 범위는 이 맥북의 Chrome 세션이다.
- 정적 분석 이슈 0건, 일반 테스트 54개 통과(캡처 전용 1개 기본 스킵). 360px에서 1.5배·2배 텍스트와 키보드 전용 완주·재도전을 위젯 테스트로 검증했다. `SPRINT_4=true` 캡처 7장을 생성했다. 타이틀 (`sprint4-desktop-title.png`) · 스테이지 목록 (`sprint4-mobile-stages.png`) · 전투 (`sprint4-mobile-combat.png`) · 결과 (`sprint4-desktop-result.png`) · 재도전 (`sprint4-desktop-retry.png`)
- 웹 릴리스 44,414,423바이트. `/`와 `/release_guardian/` 빌드, 아이콘·매니페스트·OG 메타데이터, 하위 경로의 정적 리소스 HTTP 응답을 확인했다. macOS 릴리스 v0.2.0+2의 번들 ID `dev.curogom.releaseguardian`, 로컬 코드서명 검증 및 Flutter 렌더러 시작을 확인했다. GitHub Actions는 `actionlint`를 통과했다. [배포 및 서명 절차](RELEASE.md)

### 출시 전 브라우저 플레이 검수

- **macOS Safari 26.5.2**에서 빠른 훈련을 선택해 포탑 세 개를 배치하고 코어 8/8, S등급 2,500점으로 승리했다. 결과 화면의 재도전으로 웨이브·크레딧·포탑을 초기화한 뒤 다시 포탑을 놓고 발사까지 확인했다. 최종 수정 빌드를 새로고침한 뒤에도 최고 기록이 복원됐다. 승리 결과 (`release-qa-safari-result.jpg`) · 재도전 전투 (`release-qa-safari-retry-combat.jpg`)
- **Playwright Firefox 159.0 테스트 빌드**에서 빠른 훈련을 코어 8/8, S등급 2,500점으로 마치고, 결과에서 재도전해 다시 배치하고 명중까지 확인했다. 승리 결과 (`release-qa-firefox-result.jpg`) · [Playwright 브라우저 문서](https://playwright.dev/docs/browsers)
- **macOS 정식 Firefox 160.0.1**에서 빠른 훈련 표준을 선택해 세 포탑을 배치하고 투사체 발사를 확인했다. 3웨이브를 모두 막아 코어 8/8, S등급 2,500점으로 승리했다. 결과의 재도전 버튼을 누르면 1웨이브, 8크레딧, 빈 포탑 슬롯으로 돌아왔다.
- **iPhone 17 Pro, iOS 26.0 Safari 시뮬레이터**에서 터치로 스테이지 선택, 세 포탑 배치, 3웨이브 승리(코어 8/8, S등급 2,500점)와 재도전을 확인했다. 첫 가로 회전에서 안전 영역을 제외한 폭과 전체 화면 폭이 서로 다른 레이아웃을 골라 전투 버튼이 사라졌다. 두 위치에서 같은 레이아웃 기준을 사용하도록 수정했다. 새로고침 후 최고 기록이 복원됐고 가로 방향에서 포탑 배치와 시작, 저항 명중을 다시 확인했다. 수정 후 가로 전투 (`release-qa-ios-landscape-combat.jpg`) · [Apple 시뮬레이터 문서](https://developer.apple.com/documentation/safari-developer-tools/installing-xcode-and-simulators)
- **Android 16, Pixel 8 Pro 에뮬레이터의 Chrome 133.0.6943.137**에서 터치로 빠른 훈련 표준을 선택하고 세 포탑을 배치했다. 적 이동, 투사체, 명중 피해 숫자를 확인했고, 3웨이브를 모두 막아 코어 8/8, S등급 2,500점으로 승리했다. 결과에서 재도전을 누르면 1웨이브, 8크레딧, 빈 포탑 슬롯으로 돌아왔다. 모바일 실기기에서의 화면 회전·성능·햅틱 검수가 남았다.
- 가로 화면 안전 영역 회귀 테스트가 수정 전 실패하고 수정 후 통과했다. 정적 분석 이슈 0건, 일반 테스트 55개 통과(캡처 전용 1개 기본 스킵), 웹·macOS 릴리스 빌드와 웹 메타데이터 검증을 확인했다.

### UI 개편 검수

- UI-Sprint 1의 `ROUND=ui1` 캡처 7장을 확인했다. 1280×900, 360×800, 844×390에서 HUD, 세 경로, 커맨드 독이 스크롤 없이 표시된다. 포탑 직접 선택, 강화·교체·철거, Esc 닫기, 1.5배 텍스트와 배치를 위젯 테스트로 확인했다. 데스크톱 전투 (`ui1-desktop-combat.png`) · 모바일 포탑 조작 (`ui1-mobile-popover.png`) · 가로 포탑 조작 (`ui1-landscape-popover.png`)
- UI-Sprint 2의 `ROUND=ui2` 캡처 6장을 확인했다. 포탑 1~3레벨, 3종 투사체, 트래픽 폭주와 빠른 훈련의 전장 색, 진입 예고와 핫픽스 냉각 구간을 비교했다. 모션 줄이기 상태의 도로 셰브론은 정적이다. 3종 투사체 (`ui2-desktop-three-projectiles.png`) · 포탑 레벨 (`ui2-mobile-levels.png`) · 가로 핫픽스 (`ui2-landscape-hotfix.png`) · 빠른 훈련 (`ui2-mobile-drill-reduced-motion.png`)
- UI-Sprint 3의 `ROUND=ui3` 캡처 12장을 확인했다. 데스크톱과 모바일의 타이틀, 작전 맵, 상성 도감, 설정, 승리와 패배 화면을 검수했다. 1.5배·2배 텍스트 테스트를 통과했고, 주요 UI에서 기본 Material 버튼, 앱 바, 경고 모달, 진행 막대 사용을 제거했다. 작전 맵 (`ui3-desktop-stages.png`) · 모바일 상성 도감 (`ui3-mobile-codex.png`) · 모바일 결과 (`ui3-mobile-win.png`)
- Chrome 첫 배포 표준에서 튜토리얼을 마치고 세 포탑을 Lv.3까지 올렸다. 1x·2x 전환과 핫픽스의 냉각 효과를 확인했고 코어 8/8, S등급 10,700점, 차단 95건, 총소비 49크레딧으로 승리했다. 다음 작전과 다시 접속한 뒤 이어하기로 막판 수정 러시에 진입했다. 포탑 미배치 패배에서는 코어 0/8과 마지막 침입 원인이 표시됐고, 재도전에서 1웨이브, 코어 8, 10크레딧, 빈 포탑 슬롯이 복원됐다. 강화 (`ui3-chrome-upgrade-panel.jpg`) · 핫픽스 (`ui3-chrome-hotfix.jpg`) · 승리 (`ui3-chrome-result.jpg`) · 다음 작전 (`ui3-chrome-next.jpg`) · 이어하기 (`ui3-chrome-resume.jpg`) · 패배 (`ui3-chrome-loss.jpg`) · 재도전 (`ui3-chrome-retry.jpg`)
- FVM Flutter 3.50.1로 분석 이슈 0건, 일반 테스트 62개 통과와 캡처 전용 1개 스킵, 웹 릴리스 빌드와 메타데이터 검증, macOS 릴리스 빌드와 로컬 코드서명을 확인했다. UI 개편 빌드의 실기기 햅틱·화면 회전과 장시간 성능 측정, 원격 CI·운영 URL은 출시 전 확인할 항목으로 남았다.

### 출시 직전 최종 결정 사항 (추후 확정 필요)
- [ ] **출시 타깃 확정**: Web 우선 출시 vs Web + macOS vs iOS/Android 스토어 동시 출시
- [ ] **도메인 / 번들 ID 확정**: 예) `com.<org>.releaseGuardian` 및 호스팅 URL
- [ ] **오디오/아트 소스 라이선스 확인**: 번들 폰트·사운드·아이콘의 상업적 이용 가능 라이선스(SIL OFL, CC0, 자체 제작 등) 검증
