# 릴리스 가디언 로컬 Codex 인계

## 2026-11-27 범용 폰트(Pretendard v1.3.9) 전환 및 콘텐츠 확장 계획 수립 인계 (Antigravity → Codex)

브랜치: `codex/sprint-4-release`

### 1) 협소 한글 서브셋(`Guardian KR`, 899자) → 범용 `Pretendard v1.3.9` (현대 한글 11,172자 전체) 전환
- **배경**: 기존 `GuardianKR-*.ttf` 서브셋에 신규 한글 13글자(`국, 눌, 맞, 빨, 올, 잘, 져, 짝, 천, 켓, 콘, 털, 튼`)가 누락되어 Windows/Linux/Android CanvasKit 웹에서 두부 문자(`□□`) 위험이 존재했다.
- **조치**:
  - [assets/fonts/Pretendard-Regular.ttf](../assets/fonts/Pretendard-Regular.ttf) (`2.6MB`), [Pretendard-Bold.ttf](../assets/fonts/Pretendard-Bold.ttf) (`2.5MB`), [OFL.txt](../assets/fonts/OFL.txt) (SIL OFL 1.1 원본 무수정 재배포) 적용 및 구 `GuardianKR-*.ttf`·`scripts/subset_guardian_font.py` 제거.
  - [pubspec.yaml](../pubspec.yaml), [lib/ui/theme/guardian_theme.dart](../lib/ui/theme/guardian_theme.dart), [lib/ui/widgets/tactical_kit.dart](../lib/ui/widgets/tactical_kit.dart), [lib/main.dart](../lib/main.dart), [test/visual_capture_test.dart](../test/visual_capture_test.dart), [test/device_qa_capture_test.dart](../test/device_qa_capture_test.dart), [scripts/verify_web_release.py](../scripts/verify_web_release.py), [docs/ASSET_LICENSES.md](ASSET_LICENSES.md)를 `Pretendard`로 일괄 통일.
  - [test/font_coverage_test.dart](../test/font_coverage_test.dart) 신설: Regular/Bold TTF의 `cmap` 테이블을 직접 파싱해 **현대 한글 11,172자 100% + `lib/` 내 모든 라틴·한글·UI 기호 누락 0건**을 CI에서 영구 자동 검증.

### 2) 콘텐츠 확장 계획 문서화
- [docs/CONTENT_EXPANSION_PLAN.md](CONTENT_EXPANSION_PLAN.md) 신설: 현재 `v0.2.0` 이후 상용 확장(`v0.3.0 ~ v1.0.0`)을 위한 4대 필러(**무한 방어 모드 & 일일 챌린지 · 특수 기믹 빌런 & 제로데이 보스전 · 신규 2.5D 전장 맵 2종 · 보조 포탑 & 릴리스 랩 영구 강화**)와 Phase A~D 실행 티켓(`EXP-1`~`EXP-4`) 정리.

---

## 2026-11-26 iOS·Android 기기별 UI QA 및 폴더블/듀얼스크린(Galaxy Z Fold · iPhone Duo) 대응 인계 (Antigravity → Codex)

브랜치: `codex/sprint-4-release`

### 1) iOS · Android · 폴더블/듀얼스크린 13개 기기 UI QA & 결함 수정
- **대상 매트릭스** ([test/device_qa_capture_test.dart](../test/device_qa_capture_test.dart)):
  - **iOS (6종)**: iPhone 16e(`390×844`), iPhone 17 Pro 세로(`402×874`)·가로(`874×402`, 좌우 SafeArea `62px`), iPhone 17 Pro Max(`440×956`), iPad mini(`744×1133`), iPad Pro 11"(`1194×834`) + **실제 iOS 26.0 시뮬레이터 iPhone 17 Pro Safari** 라이브 렌더링 확인
  - **Android (3종)**: Galaxy S24(`360×780`), Pixel 9 Pro 세로(`412×915`)·가로(`915×412`) *(로컬 `Pixel_9_Pro_API_36` AVD는 `config.ini` 누락/`arm` QEMU2 패닉으로 부팅 불가해 Flutter 기기 프로파일 매트릭스로 전수 검증)*
  - **폴더블 / 듀얼스크린 (4종)**: Galaxy Z Fold 커버(`344×882` 초슬림 23:9), Galaxy Z Fold 평면 펼침(`768×860` 정사각형), Galaxy Z Fold Flex 테이블탑(`860×768` + 수평 반접힘 폴드), iPhone Duo 듀얼스크린(`1080×780` + 중앙 수직 힌지 `28px`)
- **발견·수정 결함**:
  1. **iPhone 17 Pro 가로 타이틀 화면 버튼 유실 수정** ([lib/ui/campaign_screens.dart](../lib/ui/campaign_screens.dart)): 양쪽 Dynamic Island SafeArea(`62px×2`) 차감 후 가용 폭(`694px`)이 기존 `710px` 분기 미만이라 세로 1단으로 떨어지며 `출격하기` 버튼이 화면 밖으로 밀리던 결함을 수정(`wide` 분기 `600px` + `shortLandscape` 컴팩트 모드, `StageScreen` `560px`).
  2. **세로 모드 우상단 포털 배지 겹침 및 상단 아치 크롭 수정** ([lib/ui/widgets/arena_lane.dart](../lib/ui/widgets/arena_lane.dart), [launch_map.dart](../lib/ui/widgets/launch_map.dart), [arena_field.dart](../lib/ui/widgets/arena_field.dart)): `portrait`에서 `entrance-0-1` 예고 배지를 포털 좌측 도로 안쪽으로 배치해 `A · 빌드`와 완전 분리, 세로 `safeMaxScale` 높이 계수를 `.97`로 보정하고 정사각형/태블릿 상·하 여백에도 소프트 블러 페더를 추가.
  3. **폴더블/듀얼스크린 전용 `DisplayFeature` 힌지 회피 레이아웃 구현** ([lib/ui/widgets/foldable_layout.dart](../lib/ui/widgets/foldable_layout.dart), [game_screen.dart](../lib/ui/game_screen.dart), [game_controls.dart](../lib/ui/widgets/game_controls.dart)):
     - 수직 힌지(**iPhone Duo / Dual-Screen**): 좌측 스크린에 전장 전체 배치(로켓 코어·포털 힌지 침범 `0px`), 우측 스크린에 HUD + 상태 티커 + **3D 상성 요약 바(`_FoldableCounterStrip`)** + 대형 포탑 카드 + 핫픽스/일시정지 컨트롤 배치. 타이틀/스테이지 선택도 힌지 좌우 2-Pane 분리.
     - 수평 반접힘 폴드(**Galaxy Z Fold Flex 테이블탑**): `SafeArea` 바깥 `safeOffset`을 전달해 힌지 위쪽에 HUD+전장, 아래쪽에 전술 컨트롤 데크를 오차 `0px`로 배치.
- **검증**: `fvm flutter analyze` 0 이슈 · `fvm flutter test` **84개 전체 통과** · `fvm flutter test test/device_qa_capture_test.dart --dart-define=DEVICE_QA=true` 14개(13기기+캡처) 통과 · `build web --release` & `verify_web_release.py` 통과.

---

## 2026-11-26 웹 정합성 보정 · 친절한 튜토리얼 · 배치 추천 가이드 · 한/영 다국어 지원 인계 (Antigravity → Codex)

브랜치: `codex/sprint-4-release`

### 0) 웹 플레이 피드백 4대 개선 (직접 처리 완료)
1. **웹 와이드/모든 해상도 스프라이트–배경 정합성 1:1 고정**
   - 원인: 기존 `Image.asset(..., fit: BoxFit.cover)`는 화면이 넓어질수록 베이스 맵이 커지는데 `LaunchMap.unitScale`이 `1.38`·`coreRadius`가 `72px` 상한에 걸려 대형 웹 뷰포트(`1440×900`, `1920×1080`)에서 포탑·코어가 받침대보다 작고 떠 보이는 현상이 발생했다.
   - 해결:
     - [lib/ui/widgets/launch_map.dart](../lib/ui/widgets/launch_map.dart): `mapScale` 및 `imageRect`를 안전 종횡비(`safeMaxScale`)로 단일 계산하고 `turretSize`(`(portrait ? 96 : 84) * mapScale`), `portalSize`(`(portrait ? 100 : 90) * mapScale`), `coreRadius`(`(portrait ? 114 : 82) * mapScale`), `unitScale`의 임의 상한을 제거해 `mapScale`에 1:1 비례 연동.
     - [lib/ui/widgets/arena_field.dart](../lib/ui/widgets/arena_field.dart): 베이스 맵을 `Positioned.fromRect(rect: map.imageRect, fit: BoxFit.fill)`로 그려 좌표계와 픽셀 오차 `0px` 달성. 울트라와이드 좌우 여백은 블러 확장 배경 + 소프트 페더로 자연스럽게 이어지도록 마감.
     - [lib/ui/widgets/arena_lane.dart](../lib/ui/widgets/arena_lane.dart) & [guardian_sprites.dart](../lib/ui/widgets/guardian_sprites.dart): 포탑 받침대 바닥 기준(`socket.dy - turretSize * 0.66`, 빈 소켓 링 `Alignment(0, 0.32)`)으로 앵커 고정. `1920×1080`, `1280×900`, `360×800`, `844×390` 4개 해상도 육안·단위 테스트 검증 완료.
2. **어디에 뭘 배치할지 즉시 알 수 있는 전술 가이드**
   - [lib/ui/widgets/arena_lane.dart](../lib/ui/widgets/arena_lane.dart): 진입구 예고 배지를 일반 번개 아이콘(`⚡`)에서 **실제 다가올 3D 버그 미니 스프라이트(`VillainSprite`)**로 교체(웨이브 시작 전·인터미션·전투 중 모두 표시, 호버 툴팁으로 추천 포탑 안내).
   - [lib/ui/widgets/arena_lane.dart](../lib/ui/widgets/arena_lane.dart) & [guardian_sprites.dart](../lib/ui/widgets/guardian_sprites.dart): 하단에서 포탑을 선택하면 해당 포탑의 카운터 대상 버그가 예고/출현한 경로의 빈(또는 비상성) 소켓이 황금빛으로 발광하며 **`추천 ✓` / `MATCH ✓`** 배지를 표시.
3. **친절한 4단계 인터랙티브 튜토리얼 강화**
   - [lib/ui/widgets/mission_brief.dart](../lib/ui/widgets/mission_brief.dart): `TutorialCue`를 2줄 친절 안내 문구 + 인라인 `경로 확인` / `설명 마치기` 버튼(`tutorial-cue-next`)으로 확장하고, 4단계(`도구 상성`)에서는 `테스트 → 회귀`, `리뷰 → 판단`, `샌드박스 → 환경` 3D 스프라이트 상성 띠를 시각적으로 노출.
   - [lib/ui/widgets/arena_lane.dart](../lib/ui/widgets/arena_lane.dart) & [game_controls.dart](../lib/ui/widgets/game_controls.dart): 2단계에서 A 소켓 바로 위에 오렌지색 화살표 콜아웃(`↓ 여기에 테스트 배치!`)과 황금 링 스포트라이트 표시, 3단계에서는 `[시작]` 버튼을 앰버 컬러로 강조.
4. **한국어(KO) / 영어(EN) 전체 다국어(i18n) 지원**
   - [lib/l10n/app_strings.dart](../lib/l10n/app_strings.dart): `AppLocale { ko, en }`, `GuardianLocale` `InheritedWidget`, 전체 UI·스테이지·웨이브·튜토리얼·전투 상태 메시지(`translateEngineMessage`)·12종 Flutter 버그 도감 영문 번역 카탈로그 신설.
   - [lib/state/player_profile.dart](../lib/state/player_profile.dart) & [lib/main.dart](../lib/main.dart): 언어 설정 영속 저장(`SharedPreferencesAsync`) 및 `ListenableBuilder` 즉시 반영(기본값 `ko`로 기존 테스트 100% 호환).
   - [lib/ui/campaign_screens.dart](../lib/ui/campaign_screens.dart) & [lib/ui/widgets/player_settings.dart](../lib/ui/widgets/player_settings.dart): 타이틀 화면 원탭 언어 토글(`Key('title-locale')`) 및 설정 모달 `한국어` / `English` 선택 버튼(`Key('locale-ko')`, `Key('locale-en')`) 추가.
   - [lib/ui/theme/guardian_theme.dart](../lib/ui/theme/guardian_theme.dart) & [tactical_kit.dart](../lib/ui/widgets/tactical_kit.dart): `fontFamilyFallback` 추가.
- **신규 자동화 테스트**: [test/alignment_and_i18n_test.dart](../test/alignment_and_i18n_test.dart) (와이드 해상도 선형 스케일링·포털 3D 예고·`추천 ✓` 소켓 전환·한/영 UI 전환 및 프로필 저장 검증, 총 **71개 테스트 통과**).

---

## 2026-11-26 방안 A (풀 2.5D 페인티드 맵 + 3D 토이 스프라이트) 및 미세 디테일링 인계 (Antigravity → Codex)

브랜치: `codex/sprint-4-release`

### 1) 방안 A — 키 아트와 실제 인게임 화면 간극 완전 해소
- **전장 베이스 맵 2종 제작**: `launch-campus.webp`와 동일한 3D 토이 디오라마 화풍으로 버그·포탑·중앙 로켓만 제거한 전용 베이스 맵 2종 생성 및 WebP 경량화
  - [assets/art/battlefield-map-wide.webp](../assets/art/battlefield-map-wide.webp) (`1376×832`, 116KB — 데스크톱 `1280×900` 및 모바일 가로 `844×390`용)
  - [assets/art/battlefield-map-portrait.webp](../assets/art/battlefield-map-portrait.webp) (`768×1376`, 112KB — 모바일 세로 `360×800` 전용 구도)
- **3D 토이 스프라이트 16종 추출 (`assets/art/sprites/`, 총 ~140KB)**:
  - 포탑 3종(`turret-test.webp`, `turret-review.webp`, `turret-sandbox.webp`) + 중앙 릴리스 코어(`core-capsule.webp`)
  - 12종 Flutter 버그 빌런 전원(`villain-stutter.webp` ~ `villain-fold.webp`) 투명 RGBA WebP 추출
- **Flutter 정밀 좌표·위젯 통합**:
  - [lib/ui/widgets/guardian_sprites.dart](../lib/ui/widgets/guardian_sprites.dart): `TurretSprite`(빈 소켓 `+` 링 / 설치 시 3D 스프라이트 + 조준 플립 + 발사 반동 + Lv.2~3 업그레이드 링·별 뱃지), `VillainSprite`(12종 3D 스프라이트 + 피격 플래시 + 도감 미조우 실루엣), `CoreCapsuleSprite`(3D 로켓 코어 + 손상 틴트 + 하단 세그먼트 무결성 바), `allGuardianArtAssets` 프리캐시 목록 신설.
  - [lib/ui/widgets/launch_map.dart](../lib/ui/widgets/launch_map.dart): `BoxFit.cover` 기반 `_imageRect`와 정규화 월드 좌표 `_img(nx, ny)`로 와이드/세로 베이스 맵의 6개 포털·도로 곡선·3개 포탑 소켓·중앙 코어를 1:1 매핑. `LaunchRoadPainter`는 핫픽스 하이라이트 리본만, `LaunchPortalPainter`는 활성 포털 글로우만, `LaunchCapsulePainter`는 받침대 무결성 게이지만 그리도록 정리.
  - [lib/ui/widgets/arena_field.dart](../lib/ui/widgets/arena_field.dart), [arena_lane.dart](../lib/ui/widgets/arena_lane.dart), [enemy_actor.dart](../lib/ui/widgets/enemy_actor.dart), [game_controls.dart](../lib/ui/widgets/game_controls.dart), [villain_codex.dart](../lib/ui/widgets/villain_codex.dart), [campaign_screens.dart](../lib/ui/campaign_screens.dart): 전장·커맨드 독·작전 브리핑·상성 가이드·버그 도감 전체를 동일 3D 토이 스프라이트로 통일.
  - [lib/ui/widgets/launch_scenery.dart](../lib/ui/widgets/launch_scenery.dart): 베이스 맵으로 대체된 구버전 프로시저럴 소품 제거, 그림자/깊이 정렬 모델(`LaunchPiece`, `GroundShadowPainter`)만 유지.
  - [test/widget_test.dart](../test/widget_test.dart), [test/visual_capture_test.dart](../test/visual_capture_test.dart): 구버전 `scenery-*` 검증을 `battlefield-map`·깊이 정렬·비중첩 검증 및 `allGuardianArtAssets` 프리캐시로 갱신.

### 2) 미세 디테일링 (커밋 `9193134`)

1. **모바일 가로(`844×390`) 상태 티커 한국어 어절 줄바꿈 보정**
   - 파일: [lib/ui/widgets/status_message.dart](../lib/ui/widgets/status_message.dart)
   - 내용: `wrapCompact` 모드(가로 우측 커맨드 레일)에서 좌우 패딩을 `10px → 6px`, 폰트 크기를 `11px → 10px`로 조정했다.
   - 이유: 기존 `844×390` 캡처에서 `1단계 시작: 초록불` / `의 함정`으로 어절 중간이 끊기던 문제를 `1단계 시작: 초록불의` / `함정`으로 자연스럽게 개선. 기존 테스트(`expect(tester.widget<Text>(status).data, '1단계 시작: 초록불의 함정')` 및 `1.5x` 2줄 검증, 전장 면적 비율 `0.65~0.80`)를 모두 깨뜨리지 않고 유지했다.
   - 증거: [polish-landscape-combat.png](visual-evidence/polish-landscape-combat.png) 재생성 및 육안 확인 완료.

2. **30초 캠퍼스 배경음 경량화 (`uplink.wav` 1.4MB → `uplink.m4a` 255KB)**
   - 배경: 30초 리마스터링 BGM이 비압축 WAV(1.4MB)로 번들돼 웹 전송 용량이 커진 문제를 해결했다. 13개 단발 효과음(`4.7KB~45KB`)은 저지연 디코딩을 위해 기존 WAV를 유지한다.
   - 변경 파일:
     - [scripts/generate_game_audio.py](../scripts/generate_game_audio.py): `uplink` 합성 후 임시 WAV를 `ffmpeg`(`-c:a aac -b:a 64k -movflags +faststart`, 없을 시 `afconvert`)로 인코딩해 `assets/audio/uplink.m4a`를 생성하고 구 `uplink.wav`를 정리하도록 변경.
     - `assets/audio/uplink.m4a` 생성(255KB, 정확히 30.0초, 모노 24kHz AAC) 및 `assets/audio/uplink.wav` 삭제 (`assets/audio/` 총 용량 `1.6MB → 528KB`, BGM 82% 절감).
     - [lib/audio/platform_audio_web.dart](../lib/audio/platform_audio_web.dart): `decode('uplink', ext: 'm4a')`로 BGM 로드, SFX는 기본 `ext: 'wav'` 유지.
     - [macos/Runner/MainFlutterWindow.swift](../macos/Runner/MainFlutterWindow.swift): `player(_ name: String, ext: String = "wav")`로 확장해 `player("uplink", ext: "m4a")` 로드.
     - [scripts/verify_web_release.py](../scripts/verify_web_release.py): 웹 릴리스 자산 검증 대상을 `assets/assets/audio/uplink.m4a`로 갱신.
     - [docs/ASSET_LICENSES.md](ASSET_LICENSES.md), [docs/PRODUCTION_ROADMAP.md](PRODUCTION_ROADMAP.md): `uplink.m4a` 및 `P2-1` 완료 내역 반영.

### 검증 결과 (2026-11-26 직접 실행)
- `python3 scripts/generate_game_audio.py` → `uplink.m4a` (255KB) + SFX WAV 13개 정상 생성
- macOS `AVAudioPlayer(contentsOf: uplink.m4a)` → `OK duration=30.0 ch=1` 확인
- `fvm flutter analyze` → **No issues found**
- `fvm flutter test` → **67 passed** (캡처 전용 1개 기본 skip)
- `fvm flutter test test/visual_capture_test.dart --dart-define=CAPTURE=true --dart-define=ROUND=polish` → **1 passed**, `polish-landscape-combat.png` 육안 확인 통과
- `fvm flutter build web --release --no-web-resources-cdn` → **Built build/web** (Wasm dry run 성공)
- `python3 scripts/verify_web_release.py build/web /` → **Verified web release metadata and assets at /**

### Codex가 다음 작업 시 유의할 컨텍스트
- 오디오 재생성 시 `uplink.m4a` 인코딩을 위해 `ffmpeg`(권장, 정확한 30.0s edit-list 보존) 또는 macOS `afconvert`가 필요하다.
- `uplink.m4a`의 실제 Chrome/Safari/Firefox 브라우저 루프 경계(30초→0초 전환) 청음 확인과 `codex/sprint-4-release` → `main` 병합, 원격 CI/Pages 배포(`T5-2`), 실기기 최종 QA(`T6-1`)가 출시 전 남은 단계다.

---

## 2026-11-23 초기 인계 기록 (보존)

2026년 11월 23일. 작업 폴더는 `/Users/curogom/dev/release_guardian`이다. 현재 작업 트리에 구현, 테스트, 비교 이미지가 있다. 원래 초기 스테이징을 보존했으며 이번 변경은 작업 트리와 새 파일에 있다. Flutter 3.50.1, Dart 3.14.0, `material_ui`를 유지했다.

- 3레인 전장을 네온 회로로 다시 그리고 위협 유형별 문양, 방어 장비, 최종 릴리스 서버를 구분했다. 배치, 타격, 누출, 웨이브 준비, 승패를 화면에 표시한다.
- 360px에서 장비와 게임 제어를 하단에 고정했다. 다중 위협 이름 겹침을 수정하고, 일시정지 및 웨이브 준비 안내를 상단에 배치했다. 모션 감소 설정과 결과 화면의 재도전 버튼을 추가했다.
- 테스트·코드 리뷰·샌드박스, 크레딧과 상성, 세 웨이브 및 웨이브 사이 재배치, 시작·일시정지·재시작, 승패 규칙을 보존했다.
- `fvm flutter test` 11개 통과. macOS에서 선택 실행하는 실제 프레임 캡처 1개 통과. `fvm flutter analyze` 이상 없음. `fvm flutter build web --release --no-web-resources-cdn` 성공.
- 데스크톱 1280×900, 모바일 360×800에서 실제 위젯 플레이를 캡처했다. 승리(3웨이브, 무결성 8)와 패배(2웨이브, 무결성 0)를 확인했다.

사용성과 정보 전달은 검토 기준을 충족했다. 상용 게임 수준의 아트·연출은 부분 충족이며, 캐릭터 아트·피격과 파괴 연출·사운드가 남아 있다. 브라우저와 네이티브 앱에서의 수동 플레이 및 실제 기기 성능은 아직 확인하지 않았다.

- [루프별 검토와 판정](VISUAL_REVIEW.md)
- [전후 이미지 비교](visual-review.html)
- 최종 360px 다중 위협 화면 (`final-mobile-crowded.png`)

플레이는 `fvm flutter run -d chrome`으로 시작한다. macOS에서 캡처를 재현하려면 `fvm flutter test test/visual_capture_test.dart --dart-define=CAPTURE=true --dart-define=ROUND=review`를 실행한다.

이 인계는 사용자가 로컬 Codex에서 다음 작업을 지정할 수 있도록 현재 상태를 남기는 것이다. 새 구현을 시작하기 전에 사용자의 다음 지시를 기다린다.
