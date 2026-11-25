# 릴리스 가디언 로컬 Codex 인계

## 2026-11-26 미세 디테일링 인계 (Antigravity → Codex)

브랜치: `codex/sprint-4-release` (직전 Codex 마감 커밋 `bf461a9` 이후 작업)

### 직접 처리한 변경 사항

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
