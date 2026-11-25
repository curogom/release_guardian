# 릴리스 가디언

**여섯 진입구에서 오류가 몰려온다.** 세 길목에 테스트, 코드 리뷰, 샌드박스 포탑을 배치해 세 웨이브 동안 중앙의 릴리스 캡슐을 지키는 Flutter 디펜스 게임이다. 전투에서 빌런을 만나고 차단하면, 버그 도감에서 모티브가 된 Flutter 이슈를 열어 볼 수 있다.

## 시작

Flutter **3.50.1**을 FVM으로 고정했다. Flutter 공식 Material UI 패키지를 사용하며 별도 계정, API 키, 백엔드는 필요 없다.

```sh
cd ~/dev/release_guardian
fvm flutter pub get
fvm flutter run -d chrome
```

macOS 네이티브에서 실행하려면 Xcode 설정이 된 Mac에서 `fvm flutter run -d macos`를 사용한다.

## 플레이

- 오류에는 상대하기 좋은 도구가 있다. 회귀 오류에는 **테스트**, 로직 누락에는 **코드 리뷰**, 환경·설정 오류에는 **샌드박스**.
- 포탑을 고르고 세 길 중 하나의 배치 칸을 눌러 설치한다. 작전에서는 포탑을 교체하거나 철거하면 설치·강화에 쓴 크레딧의 절반을 돌려받는다.
- 몬스터는 왼쪽 진입문에서 오른쪽 릴리스 본부로 걸어온다. 포탑은 같은 길의 몬스터를 향해 투사체를 쏜다.
- 명중하면 약점·저항과 피해량이 잠깐 표시되고, 몬스터가 파괴된 자리에 파편이 남는다. 적이 본부에 도착하면 전장 가장자리가 붉게 밝아진다.
- 오류가 끝까지 지나가면 안정성이 깎인다. 안정성을 남겨 세 웨이브를 버티면 승리하고, 0이 되면 릴리스를 보류한다. 웨이브가 바뀌면 자동으로 대기한다. 일시정지 중에도 도구를 배치할 수 있다.
- **스테이지 선택**에서 **첫 배포** 또는 **빠른 훈련**을 고른다. 첫 배포는 A 길에 테스트를 놓는 튜토리얼로 시작한다. 작전을 클리어하면 다음 작전이 열리고, 표준·하드코어의 최고 기록을 각각 볼 수 있다.
- **전술 관리**에서 포탑을 최대 Lv.3까지 강화하거나 철거할 수 있다. 적이 있는 길에 **핫픽스**를 쓰면 6크레딧을 소비해 1배속 기준 2초 동안 이동을 늦춘다.
- **전투 결과**에서 등급, 점수, 차단 수, 남은 무결성, 소비 크레딧을 확인한다. 패배하면 마지막으로 통과한 오류와 경로를 알려준다. 같은 작전에 재도전하거나 스테이지 목록과 메인으로 돌아갈 수 있다.
- 첫 조작 뒤 배경음과 효과음이 재생된다. 스피커 버튼에서 음소거와 두 음량을 조절할 수 있다. **모션 줄이기**는 전투 애니메이션을 줄이며 사운드 설정은 별도로 적용된다.
- **설정**에서 1배속·2배속을 고르거나 튜토리얼을 초기화할 수 있다. 게임 기록, 해금, 설정은 이 기기에 저장한다.

키보드로는 `1/2/3`으로 포탑 선택, `Q/W/E` 또는 `A/S/D`로 각 길에 배치, `Space`로 시작·일시정지·계속, `R`로 재시작, `M`으로 음소거, `F`로 배속을 전환한다. 타이틀의 **상성 도감**에서도 확인할 수 있다.

게임 속 오류와 릴리스는 모두 가상이다. 외부 서비스나 실제 배포에 연결되지 않는다.

## 검증

```sh
fvm flutter analyze
fvm flutter test
fvm flutter build web --release --no-web-resources-cdn
```

- [시나리오와 20초 소개](docs/SCENARIO.md)
- [출시 빌드, GitHub Pages, macOS 서명·공증](docs/RELEASE.md)
- `lib/engine/guard_game.dart`: 결정론적 게임 규칙과 틱별 전투 이벤트
- `lib/engine/stage_catalog.dart`: 스테이지별 웨이브 문구, 적 조합과 진입 규칙
- `lib/state/guard_controller.dart`: 게임 세션, 타이머, 일시정지, 도구 선택
- `lib/ui/`: 화면, 위젯, 테마. 앱 진입점은 `lib/main.dart`.

## 비주얼 검토

- [반복 개선과 최종 기준 판정](docs/VISUAL_REVIEW.md)
- [이전/이후 이미지 검토 페이지](docs/visual-review.html)
- [새 전장의 투사체](docs/visual-evidence/battlefield-desktop-combat.png) · [360px 명중 장면](docs/visual-evidence/battlefield-mobile-impact.png)
- [Sprint 2 혼합 웨이브](docs/visual-evidence/sprint2-desktop-mixed-wave.png) · [360px 전술 관리](docs/visual-evidence/sprint2-mobile-tactics.png) · [결과](docs/visual-evidence/sprint2-mobile-win.png)
- [Sprint 3 저항 표시](docs/visual-evidence/sprint3-desktop-resist.png) · [360px 파괴](docs/visual-evidence/sprint3-mobile-destroy.png) · [본부 누출](docs/visual-evidence/sprint3-mobile-breach-vfx.png)
- [Sprint 4 타이틀](docs/visual-evidence/sprint4-desktop-title.png) · [스테이지 목록](docs/visual-evidence/sprint4-mobile-stages.png) · [전투 결과](docs/visual-evidence/sprint4-desktop-result.png)
- 360px 고정 하단 조작과 모션 감소를 지원한다. 실제 Flutter 프레임 캡처는 `fvm flutter test test/visual_capture_test.dart --dart-define=CAPTURE=true --dart-define=ROUND=review`로 재현한다(macOS).
- `docs/visual-evidence/`에는 인계 당시 이미지와 스프린트 검수에 쓴 캡처를 보존한다. 로컬 재검토용 `review-*.png`는 Git에서 제외한다. 새 검수 기록에는 별도의 `ROUND` 이름을 사용한다.
- Sprint 2 작전의 캡처는 같은 테스트에 `--dart-define=SPRINT_2=true`를 추가해 재현한다.
- Sprint 3 캡처는 같은 테스트에 `--dart-define=SPRINT_3=true --dart-define=ROUND=sprint3`를 사용한다. [아트·사운드·폰트 출처](docs/ASSET_LICENSES.md)
- Sprint 4 캡처는 `--dart-define=SPRINT_4=true --dart-define=ROUND=sprint4`를 사용한다.

## Git 작업 방식

`main`에는 Sprint 1 기준점을 두었다. 후속 작업은 현재 검증된 작업 위에 별도 브랜치를 만들고, 구조 변경과 동작 변경, 검수 기록을 필요한 단위로 나눠 커밋한다.
